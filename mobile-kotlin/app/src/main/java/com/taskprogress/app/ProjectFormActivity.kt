package com.taskprogress.app

import android.os.Bundle
import android.view.View
import android.widget.AutoCompleteTextView
import android.widget.Button
import android.widget.CheckBox
import android.widget.LinearLayout
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.User
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.PROJECT_STATUSES
import com.taskprogress.app.ui.asDateField
import com.taskprogress.app.ui.projectStatusLabel
import com.taskprogress.app.ui.setOptions
import com.taskprogress.app.ui.showFieldErrors
import com.taskprogress.app.ui.toApiDate
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate

/** Création (avec choix des membres) ou modification d'un projet. */
class ProjectFormActivity : BaseActivity() {

    private val projectId by lazy { intent.getIntExtra("projectId", 0) }
    private val editing get() = projectId != 0
    private var start: LocalDate? = LocalDate.now()
    private var end: LocalDate? = null
    private var status = "active"
    private val memberChecks = mutableMapOf<Int, CheckBox>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_project_form)
        setupToolbar(if (editing) "Modifier le projet" else "Nouveau projet")
        findViewById<Button>(R.id.save).apply {
            text = if (editing) "Enregistrer" else "Créer le projet"
            setOnClickListener { save() }
        }
        if (editing) {
            findViewById<View>(R.id.members_title).visibility = View.GONE
            findViewById<View>(R.id.members).visibility = View.GONE
            call({ Api.project(projectId) }) { p ->
                findViewById<TextInputEditText>(R.id.name).setText(p.name)
                findViewById<TextInputEditText>(R.id.description).setText(p.description)
                start = p.startDate
                end = p.endDate
                status = p.status
                bindFields()
            }
        } else {
            bindFields()
            call({ Api.users("employee", "active", null) }) { showEmployees(it) }
        }
    }

    private fun bindFields() {
        findViewById<TextInputEditText>(R.id.start).asDateField({ start }) { start = it }
        findViewById<TextInputEditText>(R.id.end).asDateField({ end }) { end = it }
        findViewById<AutoCompleteTextView>(R.id.status).setOptions(this,
            PROJECT_STATUSES.map { projectStatusLabel(it) }, PROJECT_STATUSES.indexOf(status)) { status = PROJECT_STATUSES[it] }
    }

    private fun showEmployees(employees: List<User>) {
        val container = findViewById<LinearLayout>(R.id.members)
        employees.forEach { e ->
            val box = CheckBox(this).apply { text = "${e.fullName}  ·  ${e.jobTitle}" }
            memberChecks[e.id] = box
            container.addView(box)
        }
    }

    private fun save() {
        val nameLayout = findViewById<TextInputLayout>(R.id.name_layout)
        val endLayout = findViewById<TextInputLayout>(R.id.end_layout)
        val startLayout = findViewById<TextInputLayout>(R.id.start_layout)
        val name = findViewById<TextInputEditText>(R.id.name).text.toString().trim()
        nameLayout.error = if (name.length < 3) "Au moins 3 caractères." else null
        startLayout.error = if (start == null) "Date obligatoire." else null
        endLayout.error = when {
            end == null -> "Date obligatoire."
            start != null && end!!.isBefore(start) -> "La fin doit suivre le début."
            else -> null
        }
        if (nameLayout.error != null || startLayout.error != null || endLayout.error != null) return

        val body = JSONObject()
            .put("name", name)
            .put("description", findViewById<TextInputEditText>(R.id.description).text.toString().trim())
            .put("start_date", toApiDate(start!!))
            .put("end_date", toApiDate(end!!))
            .put("status", status)
        if (!editing) body.put("member_ids", JSONArray(memberChecks.filterValues { it.isChecked }.keys.toList()))

        val button = findViewById<Button>(R.id.save)
        button.isEnabled = false
        call({ if (editing) Api.updateProject(projectId, body) else Api.createProject(body) }, onError = { error ->
            button.isEnabled = true
            showFieldErrors(error.fieldErrors, mapOf("name" to nameLayout, "start_date" to startLayout, "end_date" to endLayout))
            toast(error.message ?: "")
        }) {
            toast(if (editing) "Projet modifié." else "Projet créé.")
            finish()
        }
    }
}
