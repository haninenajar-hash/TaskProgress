package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.widget.Button
import android.widget.ProgressBar
import android.widget.TextView
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Session
import com.taskprogress.app.ui.BaseActivity

/** Écran de démarrage : restaure la session enregistrée et vérifie qu'elle est toujours valide. */
class SplashActivity : BaseActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_splash)
        androidx.core.view.WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars = false
        androidx.core.view.WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightNavigationBars = false
        findViewById<Button>(R.id.splash_retry).setOnClickListener { start() }
        findViewById<Button>(R.id.splash_settings).setOnClickListener {
            startActivity(Intent(this, SettingsActivity::class.java))
        }
        Handler(Looper.getMainLooper()).postDelayed({ start() }, 500)
    }

    private fun start() {
        setErrorVisible(null)
        if (Session.token == null) {
            open(LoginActivity::class.java)
            return
        }
        withLocalNetworkAccess {
            call({ Api.me() }, onError = { error -> setErrorVisible(error.message) }) {
                open(DashboardActivity::class.java)
            }
        }
    }

    private fun setErrorVisible(message: String?) {
        findViewById<ProgressBar>(R.id.splash_progress).visibility = if (message == null) View.VISIBLE else View.GONE
        findViewById<TextView>(R.id.splash_error).apply {
            text = message
            visibility = if (message == null) View.GONE else View.VISIBLE
        }
        val buttons = if (message == null) View.GONE else View.VISIBLE
        findViewById<Button>(R.id.splash_retry).visibility = buttons
        findViewById<Button>(R.id.splash_settings).visibility = buttons
    }

    private fun open(target: Class<*>) {
        startActivity(Intent(this, target))
        finish()
    }
}
