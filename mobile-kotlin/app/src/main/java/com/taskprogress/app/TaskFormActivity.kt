package com.taskprogress.app

import android.os.Bundle
import android.widget.AutoCompleteTextView
import android.widget.Button
import com.google.android.material.button.MaterialButtonToggleGroup
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Member
import com.taskprogress.app.data.Project
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.asDateField
import com.taskprogress.app.ui.setOptions
import com.taskprogress.app.ui.showFieldErrors
import com.taskprogress.app.ui.toApiDate
import org.json.JSONObject
import java.time.LocalDate

/** Création ou modification d'une tâche par le manager ; le responsable est choisi parmi les membres du projet. */
class TaskFormActivity : BaseActivity() {

    private val selectedTaskId by lazy { intent.getIntExtra("taskId", 0) }
    private val editing get() = selectedTaskId != 0
    private var projectId = 0
    private var assigneeId: Int? = null
    private var start: LocalDate? = LocalDate.now()
    private var due: LocalDate? = null
    private var members: List<Member> = emptyList()

    private val priorityButtons = mapOf(
        "low" to R.id.priority_low, "medium" to R.id.priority_medium,
        "high" to R.id.priority_high, "critical" to R.id.priority_critical,
    )

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_task_form)
        setupToolbar(if (editing) "Modifier la tâche" else "Nouvelle tâche")
        projectId = intent.getIntExtra("projectId", 0)
        findViewById<MaterialButtonToggleGroup>(R.id.priority).check(R.id.priority_medium)
        findViewById<Button>(R.id.save).apply {
            text = if (editing) "Enregistrer" else "Créer et attribuer"
            setOnClickListener { save() }
        }
        bindDates()

        if (editing) {
            call({ Api.task(selectedTaskId) }) { t ->
                projectId = t.projectId
                assigneeId = t.assigneeId
                start = t.startDate
                due = t.dueDate
                findViewById<TextInputEditText>(R.id.title).setText(t.title)
                findViewById<TextInputEditText>(R.id.description).setText(t.description)
                findViewById<TextInputEditText>(R.id.deliverables).setText(t.expectedDeliverables)
                findViewById<MaterialButtonToggleGroup>(R.id.priority).check(priorityButtons.getValue(t.priority))
                findViewById<AutoCompleteTextView>(R.id.project).apply { setText(t.projectName); isEnabled = false }
                bindDates()
                loadMembers()
            }
        } else {
            call({ Api.projects("current") }) { projects -> showProjects(projects) }
        }
    }

    private fun bindDates() {
        findViewById<TextInputEditText>(R.id.start).asDateField({ start }) { start = it }
        findViewById<TextInputEditText>(R.id.due).asDateField({ due }) { due = it }
    }

    private fun showProjects(projects: List<Project>) {
        findViewById<AutoCompleteTextView>(R.id.project).setOptions(this, projects.map { it.name },
            projects.indexOfFirst { it.id == projectId }) { index ->
            projectId = projects[index].id
            assigneeId = null
            findViewById<AutoCompleteTextView>(R.id.assignee).setText("", false)
            loadMembers()
        }
        if (projectId != 0) loadMembers()
    }

    /** Seuls les membres actifs du projet peuvent être responsables (règle vérifiée aussi par l'API). */
    private fun loadMembers() {
        call({ Api.project(projectId) }) { project ->
            members = project.members.filter { it.status == "active" }
            val layout = findViewById<TextInputLayout>(R.id.assignee_layout)
            layout.helperText = if (members.isEmpty()) "Ajoutez d'abord des membres au projet." else null
            findViewById<AutoCompleteTextView>(R.id.assignee).setOptions(this,
                members.map { "${it.fullName}  ·  ${it.jobTitle}" }, members.indexOfFirst { it.id == assigneeId }) { index ->
                assigneeId = members[index].id
            }
        }
    }

    private fun save() {
        val projectLayout = findViewById<TextInputLayout>(R.id.project_layout)
        val titleLayout = findViewById<TextInputLayout>(R.id.title_layout)
        val assigneeLayout = findViewById<TextInputLayout>(R.id.assignee_layout)
        val startLayout = findViewById<TextInputLayout>(R.id.start_layout)
        val dueLayout = findViewById<TextInputLayout>(R.id.due_layout)
        val title = findViewById<TextInputEditText>(R.id.title).text.toString().trim()

        projectLayout.error = if (projectId == 0) "Choisissez un projet." else null
        titleLayout.error = if (title.length < 3) "Au moins 3 caractères." else null
        assigneeLayout.error = if (assigneeId == null) "Choisissez un employé responsable." else null
        startLayout.error = if (start == null) "Date obligatoire." else null
        dueLayout.error = when {
            due == null -> "Date obligatoire."
            start != null && due!!.isBefore(start) -> "L'échéance précède le début."
            else -> null
        }
        if (listOf(projectLayout, titleLayout, assigneeLayout, startLayout, dueLayout).any { it.error != null }) return

        val checked = findViewById<MaterialButtonToggleGroup>(R.id.priority).checkedButtonId
        val body = JSONObject()
            .put("title", title)
            .put("description", findViewById<TextInputEditText>(R.id.description).text.toString().trim())
            .put("assignee_id", assigneeId)
            .put("priority", priorityButtons.entries.first { it.value == checked }.key)
            .put("start_date", toApiDate(start!!))
            .put("due_date", toApiDate(due!!))
            .put("expected_deliverables", findViewById<TextInputEditText>(R.id.deliverables).text.toString().trim())
        if (!editing) body.put("project_id", projectId)

        val button = findViewById<Button>(R.id.save)
        button.isEnabled = false
        call({ if (editing) Api.updateTask(selectedTaskId, body) else Api.createTask(body) }, onError = { error ->
            button.isEnabled = true
            showFieldErrors(error.fieldErrors, mapOf("title" to titleLayout, "assignee_id" to assigneeLayout,
                "start_date" to startLayout, "due_date" to dueLayout, "project_id" to projectLayout))
            toast(error.message ?: "")
        }) {
            toast(if (editing) "Tâche modifiée." else "Tâche créée et attribuée.")
            finish()
        }
    }
}
