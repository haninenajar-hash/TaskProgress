package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.EditText
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.material.appbar.MaterialToolbar
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Comment
import com.taskprogress.app.data.Session
import com.taskprogress.app.data.Task
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.DeliverableView
import com.taskprogress.app.ui.addInfo
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.addText
import com.taskprogress.app.ui.asTag
import com.taskprogress.app.ui.bindHistory
import com.taskprogress.app.ui.color
import com.taskprogress.app.ui.dp
import com.taskprogress.app.ui.dueLabel
import com.taskprogress.app.ui.fillRows
import com.taskprogress.app.ui.formatDate
import com.taskprogress.app.ui.formatDateTime
import com.taskprogress.app.ui.priorityColor
import com.taskprogress.app.ui.priorityLabel
import com.taskprogress.app.ui.setProgress
import com.taskprogress.app.ui.statusColor
import com.taskprogress.app.ui.statusLabel
import com.taskprogress.app.ui.timeAgo

/** Détail d'une tâche : informations, actions selon le rôle, livrables, commentaires et historique. */
class TaskDetailActivity : BaseActivity() {

    private val selectedTaskId by lazy { intent.getIntExtra("taskId", 0) }
    private lateinit var content: LinearLayout
    private var task: Task? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        content = findViewById(R.id.content)
        setupToolbar("Tâche")
    }

    override fun onResume() {
        super.onResume()
        load()
    }

    private fun load() {
        if (task == null) showLoading()
        call({ Api.task(selectedTaskId) }, onError = { showError(it.message ?: "") { load() } }) {
            task = it
            showContent()
            render(it)
        }
    }

    private fun render(t: Task) {
        setupMenu(t)
        content.removeAllViews()

        val header = layoutInflater.inflate(R.layout.view_detail_header, content, false)
        header.findViewById<TextView>(R.id.header_overline).text = t.projectName
        header.findViewById<TextView>(R.id.header_title).text = t.title
        header.findViewById<TextView>(R.id.header_tag).asTag(statusLabel(t.status), statusColor(t.status))
        header.findViewById<TextView>(R.id.header_tag2).apply {
            visibility = View.VISIBLE
            text = "Priorité ${priorityLabel(t.priority).lowercase()}"
            setTextColor(color(priorityColor(t.priority)))
        }
        if (t.isOverdue) header.findViewById<TextView>(R.id.header_tag3).apply {
            visibility = View.VISIBLE
            asTag("En retard", R.color.danger)
        }
        header.findViewById<TextView>(R.id.header_text).visibility = View.GONE
        header.findViewById<TextView>(R.id.header_caption).visibility = View.GONE
        setProgress(header.findViewById(R.id.progress_bar), header.findViewById(R.id.progress_text), t.progress)
        content.addView(header)

        val info = content.addPanel()
        info.addInfo("Responsable", t.assigneeName.ifEmpty { "Non attribuée" })
        info.addInfo("Créée par", "${t.createdByName}  ·  ${formatDate(t.createdAt?.toLocalDate())}")
        info.addInfo("Début", formatDate(t.startDate))
        info.addInfo("Échéance", "${formatDate(t.dueDate)}  (${dueLabel(t.dueDate, t.isDone)})", if (t.isOverdue) R.color.danger else null)
        t.completedAt?.let { info.addInfo("Terminée le", formatDateTime(it)) }

        if (!t.isArchived) actions(t)

        content.addSection("Description")
        content.addPanel(padding = 16).addText(t.description.ifEmpty { "Aucune description." })
        content.addSection("Livrables attendus")
        content.addPanel(padding = 16).addText(t.expectedDeliverables.ifEmpty { "Non précisés." })

        content.addSection("Livrables déposés (${t.deliverables.size})")
        val deliverables = content.addPanel()
        if (t.deliverables.isEmpty()) deliverables.addText("Aucun livrable déposé", styleSmall = true).setPadding(dp(16), dp(18), dp(16), dp(18))
        t.deliverables.forEachIndexed { i, d ->
            if (i > 0) deliverables.addView(com.taskprogress.app.ui.divider(this))
            val canReview = isManager && d.isPending && !t.isArchived
            deliverables.addView(DeliverableView.create(this, deliverables, d, if (canReview) {
                { openReview(d.id) }
            } else null))
        }

        content.addSection("Commentaires (${t.comments.size})")
        val comments = content.addPanel()
        comments.fillRows(t.comments, R.layout.row_comment, "Aucun commentaire") { row, c -> bindComment(row, c) }
        if (!t.isArchived) addCommentInput(comments)

        content.addSection("Historique des modifications")
        content.addPanel().fillRows(t.history, R.layout.row_history, "Aucune modification") { row, entry ->
            bindHistory(row, entry, showProject = false)
        }
    }

    /** Boutons disponibles selon le rôle et le statut de la tâche. */
    private fun actions(t: Task) {
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), 0)
        }
        fun button(label: String, outlined: Boolean, action: () -> Unit) {
            val b = if (outlined) Button(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle) else com.google.android.material.button.MaterialButton(this)
            b.text = label
            b.setOnClickListener { action() }
            box.addView(b, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                topMargin = if (box.childCount > 0) dp(10) else 0
            })
        }
        val pending = t.deliverables.firstOrNull { it.isPending }
        val isAssignee = t.assigneeId == Session.user?.id
        if (isManager) {
            if (pending != null) button("Examiner le livrable", outlined = false) { openReview(pending.id) }
            button("Statut et avancement", outlined = true) { openUpdate() }
        } else if (isAssignee) {
            when {
                t.isDone -> box.addText("Tâche validée par le manager.", styleSmall = true)
                t.status == "pending_review" -> box.addText("Livrable en attente de validation par le manager.", styleSmall = true)
                else -> {
                    button("Déposer un livrable", outlined = false) {
                        startActivity(Intent(this, DeliverableUploadActivity::class.java).putExtra("taskId", t.id))
                    }
                    button("Mettre à jour", outlined = true) { openUpdate() }
                }
            }
        }
        if (box.childCount > 0) content.addView(box)
    }

    private fun openUpdate() = startActivity(Intent(this, TaskUpdateActivity::class.java).putExtra("taskId", selectedTaskId))

    private fun openReview(id: Int) = startActivity(Intent(this, DeliverableReviewActivity::class.java).putExtra("deliverableId", id))

    private fun bindComment(row: View, c: Comment) {
        row.findViewById<TextView>(R.id.comment_author).text = c.authorName
        row.findViewById<TextView>(R.id.comment_role).apply {
            visibility = if (c.authorRole == "manager") View.VISIBLE else View.GONE
            asTag("Manager", R.color.accent)
        }
        row.findViewById<TextView>(R.id.comment_date).text = timeAgo(c.createdAt)
        row.findViewById<TextView>(R.id.comment_body).text = c.body
    }

    private fun addCommentInput(panel: LinearLayout) {
        panel.addView(com.taskprogress.app.ui.divider(this))
        val row = layoutInflater.inflate(R.layout.view_comment_input, panel, false)
        val input = row.findViewById<EditText>(R.id.comment_input)
        row.findViewById<ImageButton>(R.id.comment_send).setOnClickListener {
            val body = input.text.toString().trim()
            if (body.isEmpty()) return@setOnClickListener
            it.isEnabled = false
            call({ Api.addComment(selectedTaskId, body) }, onError = { e -> it.isEnabled = true; toast(e.message ?: "") }) {
                input.text.clear()
                load()
            }
        }
        panel.addView(row)
    }

    private fun setupMenu(t: Task) {
        val toolbar = findViewById<MaterialToolbar>(R.id.toolbar)
        toolbar.menu.clear()
        if (!isManager || t.isArchived) return
        toolbar.menu.add("Modifier").setOnMenuItemClickListener {
            startActivity(Intent(this, TaskFormActivity::class.java).putExtra("taskId", t.id)); true
        }
        toolbar.menu.add("Supprimer").setOnMenuItemClickListener {
            confirm("Supprimer la tâche", "La tâche, ses commentaires et ses livrables seront supprimés définitivement.", "Supprimer") {
                call({ Api.deleteTask(t.id) }) { toast("Tâche supprimée."); finish() }
            }
            true
        }
    }
}
