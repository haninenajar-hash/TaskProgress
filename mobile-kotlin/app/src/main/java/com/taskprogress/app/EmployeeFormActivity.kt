package com.taskprogress.app

import android.os.Bundle
import android.util.Patterns
import android.view.View
import android.widget.AutoCompleteTextView
import android.widget.Button
import android.widget.LinearLayout
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Session
import com.taskprogress.app.data.User
import com.taskprogress.app.data.objects
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.Stat
import com.taskprogress.app.ui.addInfo
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.bindItem
import com.taskprogress.app.ui.fillRows
import com.taskprogress.app.ui.fillStats
import com.taskprogress.app.ui.formatDateTime
import com.taskprogress.app.ui.isStrongPassword
import com.taskprogress.app.ui.projectStatusLabel
import com.taskprogress.app.ui.setOptions
import com.taskprogress.app.ui.showFieldErrors
import org.json.JSONObject

/** Création d'un compte, ou fiche d'un utilisateur : charge de travail, projets, modification, désactivation. */
class EmployeeFormActivity : BaseActivity() {

    private val userId by lazy { intent.getIntExtra("userId", 0) }
    private val editing get() = userId != 0
    private val isSelf get() = userId == Session.user?.id
    private var role = "employee"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_employee_form)
        setupToolbar(if (editing) "Fiche utilisateur" else "Nouveau compte")
        findViewById<Button>(R.id.save).apply {
            text = if (editing) "Enregistrer" else "Créer le compte"
            setOnClickListener { save() }
        }
        bindRole()
        if (editing) {
            findViewById<TextInputLayout>(R.id.password_layout).hint = "Nouveau mot de passe (facultatif)"
            call({ Api.userDetails(userId) }) { fill(it) }
        }
    }

    private fun bindRole() {
        val labels = listOf("Employé", "Manager")
        val codes = listOf("employee", "manager")
        val field = findViewById<AutoCompleteTextView>(R.id.role)
        field.setOptions(this, labels, codes.indexOf(role)) { role = codes[it] }
        field.isEnabled = !isSelf
        if (isSelf) findViewById<TextInputLayout>(R.id.role_layout).helperText = "Vous ne pouvez pas modifier votre propre rôle."
    }

    private fun fill(data: JSONObject) {
        val user = User.fromJson(data)
        role = user.role
        findViewById<TextInputEditText>(R.id.first_name).setText(user.firstName)
        findViewById<TextInputEditText>(R.id.last_name).setText(user.lastName)
        findViewById<TextInputEditText>(R.id.email).setText(user.email)
        findViewById<TextInputEditText>(R.id.job_title).setText(user.jobTitle)
        findViewById<TextInputEditText>(R.id.department).setText(user.department)
        bindRole()
        if (!isSelf) findViewById<MaterialSwitch>(R.id.active).apply { visibility = View.VISIBLE; isChecked = user.isActive }
        findViewById<LinearLayout>(R.id.account_info).apply {
            addInfo("Compte créé le", formatDateTime(user.createdAt))
            addInfo("Dernière connexion", formatDateTime(user.lastLoginAt))
        }

        if (user.isManager) return
        val details = findViewById<LinearLayout>(R.id.details)
        val workload = data.getJSONObject("workload")
        details.addSection("Charge de travail")
        details.addPanel().fillStats(listOf(
            Stat("Ouvertes", "${workload.getInt("open")}"),
            Stat("En retard", "${workload.getInt("overdue")}", if (workload.getInt("overdue") > 0) R.color.danger else null),
            Stat("Terminées", "${workload.getInt("done")}"),
            Stat("Avancement", "${workload.getInt("progress")}%"),
        ), columns = 4)
        details.addSection("Projets")
        details.addPanel().fillRows(data.getJSONArray("projects").objects(), R.layout.row_item, "Aucun projet") { row, p ->
            bindItem(row, p.getString("name"), "", projectStatusLabel(p.getString("status")))
        }
    }

    private fun text(id: Int) = findViewById<TextInputEditText>(id).text.toString().trim()

    private fun save() {
        val firstLayout = findViewById<TextInputLayout>(R.id.first_name_layout)
        val lastLayout = findViewById<TextInputLayout>(R.id.last_name_layout)
        val emailLayout = findViewById<TextInputLayout>(R.id.email_layout)
        val passwordLayout = findViewById<TextInputLayout>(R.id.password_layout)
        val password = findViewById<TextInputEditText>(R.id.password).text.toString()

        firstLayout.error = if (text(R.id.first_name).isEmpty()) "Champ obligatoire." else null
        lastLayout.error = if (text(R.id.last_name).isEmpty()) "Champ obligatoire." else null
        emailLayout.error = if (!Patterns.EMAIL_ADDRESS.matcher(text(R.id.email)).matches()) "Adresse e-mail invalide." else null
        passwordLayout.error = when {
            !editing && password.isEmpty() -> "Le mot de passe est obligatoire."
            password.isNotEmpty() && !isStrongPassword(password) -> "8 caractères minimum, dont une lettre et un chiffre."
            else -> null
        }
        if (listOf(firstLayout, lastLayout, emailLayout, passwordLayout).any { it.error != null }) return

        val body = JSONObject()
            .put("first_name", text(R.id.first_name))
            .put("last_name", text(R.id.last_name))
            .put("email", text(R.id.email))
            .put("job_title", text(R.id.job_title))
            .put("department", text(R.id.department))
            .put("role", role)
        if (editing && !isSelf) body.put("status", if (findViewById<MaterialSwitch>(R.id.active).isChecked) "active" else "inactive")
        if (password.isNotEmpty()) body.put("password", password)

        val button = findViewById<Button>(R.id.save)
        button.isEnabled = false
        call({ if (editing) Api.updateUser(userId, body) else Api.createUser(body) }, onError = { error ->
            button.isEnabled = true
            showFieldErrors(error.fieldErrors, mapOf("email" to emailLayout, "password" to passwordLayout,
                "first_name" to firstLayout, "last_name" to lastLayout))
            toast(error.message ?: "")
        }) {
            toast(if (editing) "Compte mis à jour." else "Compte créé.")
            finish()
        }
    }
}
