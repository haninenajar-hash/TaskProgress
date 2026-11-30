package com.taskprogress.app

import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Session
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.addInfo
import com.taskprogress.app.ui.color
import com.taskprogress.app.ui.isStrongPassword

/** Paramètres : adresse du serveur (testée), mémorisation de l'e-mail, mot de passe. Accessible avant la connexion. */
class SettingsActivity : BaseActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_settings)
        setupToolbar("Paramètres")

        val url = findViewById<TextInputEditText>(R.id.api_url)
        url.setText(Session.apiUrl)
        findViewById<Button>(R.id.test_server).setOnClickListener { testServer(url.text.toString().trim().trimEnd('/')) }
        findViewById<Button>(R.id.reset_url).setOnClickListener { url.setText(Session.DEFAULT_API_URL) }

        findViewById<MaterialSwitch>(R.id.remember).apply {
            isChecked = Session.rememberEmail
            setOnCheckedChangeListener { _, checked -> Session.setRememberedEmail(checked, Session.user?.email ?: Session.rememberedEmail) }
        }

        val loggedIn = Session.token != null
        findViewById<View>(R.id.password_section).visibility = if (loggedIn) View.VISIBLE else View.GONE
        findViewById<Button>(R.id.change_password).setOnClickListener { changePassword() }

        findViewById<LinearLayout>(R.id.about).apply {
            addInfo("Application", "TaskProgress ${packageManager.getPackageInfo(packageName, 0).versionName} (Kotlin)")
            addInfo("Serveur", Session.apiUrl)
            Session.user?.let { addInfo("Compte", it.email) }
        }
    }

    private fun testServer(url: String) {
        val status = findViewById<TextView>(R.id.server_status)
        if (!url.startsWith("http://") && !url.startsWith("https://")) {
            status.text = "L'adresse doit commencer par http:// ou https://"
            status.setTextColor(color(R.color.danger))
            return
        }
        status.text = "Test en cours…"
        status.setTextColor(color(R.color.ink_secondary))
        withLocalNetworkAccess {
            call({ Api.health(url) }) { ok ->
                status.text = if (ok) "Connecté — adresse enregistrée" else "Serveur injoignable"
                status.setTextColor(color(if (ok) R.color.status_done else R.color.danger))
                if (ok) Session.setApiUrl(url)
            }
        }
    }

    private fun changePassword() {
        val currentLayout = findViewById<TextInputLayout>(R.id.current_layout)
        val newLayout = findViewById<TextInputLayout>(R.id.new_layout)
        val confirmLayout = findViewById<TextInputLayout>(R.id.confirm_layout)
        val current = findViewById<TextInputEditText>(R.id.current_password).text.toString()
        val new = findViewById<TextInputEditText>(R.id.new_password).text.toString()
        val confirm = findViewById<TextInputEditText>(R.id.confirm_password).text.toString()
        currentLayout.error = if (current.isEmpty()) "Champ obligatoire." else null
        newLayout.error = if (!isStrongPassword(new)) "8 caractères minimum, dont une lettre et un chiffre." else null
        confirmLayout.error = if (confirm != new) "Les mots de passe ne correspondent pas." else null
        if (listOf(currentLayout, newLayout, confirmLayout).any { it.error != null }) return

        call({ Api.changePassword(current, new) }, onError = { error ->
            currentLayout.error = error.fieldErrors["current_password"]
            newLayout.error = error.fieldErrors["new_password"]
            toast(error.message ?: "")
        }) {
            listOf(R.id.current_password, R.id.new_password, R.id.confirm_password).forEach { findViewById<TextInputEditText>(it).text?.clear() }
            toast("Mot de passe modifié. Vos autres sessions ont été fermées.")
        }
    }
}
