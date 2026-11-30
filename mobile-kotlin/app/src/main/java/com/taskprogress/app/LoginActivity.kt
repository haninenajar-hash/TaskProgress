package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.util.Patterns
import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.Button
import android.widget.CheckBox
import android.widget.ProgressBar
import android.widget.TextView
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Session
import com.taskprogress.app.ui.BaseActivity

class LoginActivity : BaseActivity() {

    private lateinit var email: TextInputEditText
    private lateinit var password: TextInputEditText
    private lateinit var remember: CheckBox
    private lateinit var button: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_login)
        darkSystemBars(findViewById(R.id.login_sheet))

        email = findViewById(R.id.login_email)
        password = findViewById(R.id.login_password)
        remember = findViewById(R.id.login_remember)
        button = findViewById(R.id.login_button)

        // Pattern « Se souvenir de moi » (TP3) : l'e-mail mémorisé est prérempli.
        remember.isChecked = Session.rememberEmail
        email.setText(Session.rememberedEmail)
        intent.getStringExtra("message")?.let { showError(it) }

        button.setOnClickListener { submit() }
        password.setOnEditorActionListener { _, actionId, _ ->
            if (actionId == EditorInfo.IME_ACTION_DONE) submit()
            false
        }
        findViewById<Button>(R.id.login_settings).setOnClickListener {
            startActivity(Intent(this, SettingsActivity::class.java))
        }
    }

    override fun onResume() {
        super.onResume()
        findViewById<TextView>(R.id.login_server).text = Session.apiUrl
    }

    private fun submit() {
        val emailLayout = findViewById<TextInputLayout>(R.id.login_email_layout)
        val passwordLayout = findViewById<TextInputLayout>(R.id.login_password_layout)
        val emailValue = email.text.toString().trim()
        val passwordValue = password.text.toString()
        emailLayout.error = when {
            emailValue.isEmpty() -> "L'adresse e-mail est obligatoire."
            !Patterns.EMAIL_ADDRESS.matcher(emailValue).matches() -> "Adresse e-mail invalide."
            else -> null
        }
        passwordLayout.error = if (passwordValue.isEmpty()) "Le mot de passe est obligatoire." else null
        if (emailLayout.error != null || passwordLayout.error != null) return

        setLoading(true)
        showError(null)
        withLocalNetworkAccess {
            call({ Api.login(emailValue, passwordValue) }, onError = { error ->
                setLoading(false)
                showError(error.message)
            }) {
                Session.setRememberedEmail(remember.isChecked, emailValue)
                startActivity(Intent(this, DashboardActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
            }
        }
    }

    private fun setLoading(loading: Boolean) {
        button.isEnabled = !loading
        findViewById<ProgressBar>(R.id.login_progress).visibility = if (loading) View.VISIBLE else View.GONE
    }

    private fun showError(message: String?) {
        findViewById<TextView>(R.id.login_error).apply {
            text = message
            visibility = if (message == null) View.GONE else View.VISIBLE
        }
    }
}
