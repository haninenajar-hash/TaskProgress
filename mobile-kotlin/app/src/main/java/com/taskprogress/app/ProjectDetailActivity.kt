package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Member
import com.taskprogress.app.data.Project
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.addInfo
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.addText
import com.taskprogress.app.ui.asTag
import com.taskprogress.app.ui.bindHistory
import com.taskprogress.app.ui.bindItem
import com.taskprogress.app.ui.bindTask
import com.taskprogress.app.ui.dp
import com.taskprogress.app.ui.fillRows
import com.taskprogress.app.ui.formatDate
import com.taskprogress.app.ui.inflate
import com.taskprogress.app.ui.projectStatusColor
import com.taskprogress.app.ui.projectStatusLabel
import com.taskprogress.app.ui.setProgress

class ProjectDetailActivity : BaseActivity() {

    private val projectId by lazy { intent.getIntExtra("projectId", 0) }
    private lateinit var content: LinearLayout
    private var project: Project? = null

    private val canEdit get() = isManager && project?.isArchived == false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        content = findViewById(R.id.content)
        setupToolbar("Projet")
    }

    override fun onResume() {
        super.onResume()
        load()
    }

    private fun load() {
        if (project == null) showLoading()
        call({ Api.project(projectId) }, onError = { showError(it.message ?: "") { load() } }) {
            project = it
            showContent()
            render(it)
        }
    }

    private fun render(p: Project) {
        setupMenu()
        content.removeAllViews()
        if (p.isArchived) content.addText("Projet archivé : lecture seule.", styleSmall = true)
            .apply { setPadding(dp(16), dp(10), dp(16), dp(10)) }

        val header = layoutInflater.inflate(R.layout.view_detail_header, content, false)
        header.findViewById<TextView>(R.id.header_overline).visibility = View.GONE
        header.findViewById<TextView>(R.id.header_title).text = p.name
        header.findViewById<TextView>(R.id.header_tag).asTag(projectStatusLabel(p.status), projectStatusColor(p.status))
        header.findViewById<TextView>(R.id.header_text).text = p.description.ifEmpty { "Aucune description." }
        setProgress(header.findViewById(R.id.progress_bar), header.findViewById(R.id.progress_text), p.progress)
        header.findViewById<TextView>(R.id.header_caption).text =
            "${p.doneCount}/${p.tasksCount} tâches terminées" + if (p.overdueCount > 0) "  ·  ${p.overdueCount} en retard" else ""
        content.addView(header)

        val info = content.addPanel()
        info.addInfo("Responsable", p.managerName)
        info.addInfo("Début", formatDate(p.startDate))
        info.addInfo("Fin prévue", formatDate(p.endDate))

        content.addSection(if (isManager) "Tâches (${p.tasks.size})" else "Mes tâches dans ce projet",
            if (canEdit) "Nouvelle tâche" else null) {
            startActivity(Intent(this, TaskFormActivity::class.java).putExtra("projectId", p.id))
        }
        content.addPanel().fillRows(p.tasks, R.layout.row_task, "Aucune tâche") { row, task ->
            bindTask(row, task, showProject = false, showAssignee = isManager)
            row.setOnClickListener { startActivity(Intent(this, TaskDetailActivity::class.java).putExtra("taskId", task.id)) }
        }

        content.addSection("Membres (${p.members.size})", if (canEdit) "Ajouter" else null) { addMember(p) }
        content.addPanel().fillRows(p.members, R.layout.row_item, "Aucun membre") { row, member ->
            bindItem(row, member.fullName, "${member.jobTitle}  ·  ${member.openTasks} tâche(s) ouverte(s)", initials = member.initials)
            if (canEdit) row.findViewById<ImageButton>(R.id.item_action).apply {
                visibility = View.VISIBLE
                setImageResource(R.drawable.ic_close)
                contentDescription = "Retirer ${member.fullName} du projet"
                setOnClickListener { removeMember(p, member) }
            }
        }

        content.addSection("Activité du projet")
        content.addPanel().fillRows(p.activity, R.layout.row_history, "Aucune activité") { row, entry ->
            bindHistory(row, entry, showProject = false)
        }
    }

    private fun setupMenu() {
        val toolbar = findViewById<com.google.android.material.appbar.MaterialToolbar>(R.id.toolbar)
        toolbar.menu.clear()
        if (!canEdit) return
        val p = project!!
        toolbar.menu.add("Modifier").setOnMenuItemClickListener {
            startActivity(Intent(this, ProjectFormActivity::class.java).putExtra("projectId", p.id)); true
        }
        toolbar.menu.add("Archiver").setOnMenuItemClickListener {
            confirm("Archiver le projet", "« ${p.name} » passera en lecture seule. Ses tâches restent consultables.", "Archiver") {
                call({ Api.archiveProject(p.id) }) { toast("Projet archivé."); load() }
            }
            true
        }
        toolbar.menu.add("Supprimer").setOnMenuItemClickListener {
            confirm("Supprimer le projet", "Cette action est définitive. Seul un projet sans tâche peut être supprimé.", "Supprimer") {
                call({ Api.deleteProject(p.id) }) { toast("Projet supprimé."); finish() }
            }
            true
        }
    }

    /** Liste des employés actifs qui ne sont pas encore membres, puis ajout du choix. */
    private fun addMember(p: Project) {
        call({ Api.users("employee", "active", null) }) { employees ->
            val memberIds = p.members.map { it.id }.toSet()
            val candidates = employees.filter { it.id !in memberIds }
            if (candidates.isEmpty()) {
                toast("Tous les employés actifs sont déjà membres du projet.")
                return@call
            }
            MaterialAlertDialogBuilder(this)
                .setTitle("Ajouter un membre")
                .setItems(candidates.map { "${it.fullName} — ${it.jobTitle}" }.toTypedArray()) { _, which ->
                    val user = candidates[which]
                    call({ Api.addMember(p.id, user.id) }) { toast("${user.fullName} a été ajouté au projet."); load() }
                }
                .setNegativeButton("Annuler", null)
                .show()
        }
    }

    private fun removeMember(p: Project, member: Member) {
        confirm("Retirer du projet", "Retirer ${member.fullName} de « ${p.name} » ?", "Retirer") {
            call({ Api.removeMember(p.id, member.id) }) { toast("${member.fullName} a été retiré du projet."); load() }
        }
    }
}
