package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.MenuItem
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.User
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.Stat
import com.taskprogress.app.ui.addInfo
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.asTag
import com.taskprogress.app.ui.bindHistory
import com.taskprogress.app.ui.color
import com.taskprogress.app.ui.dp
import com.taskprogress.app.ui.fillRows
import com.taskprogress.app.ui.fillStats
import com.taskprogress.app.ui.formatDate
import com.taskprogress.app.ui.formatDateTime
import org.json.JSONObject

/** Profil : informations du compte, statistiques personnelles, historique et déconnexion. */
class ProfileActivity : BaseActivity() {

    private lateinit var content: LinearLayout

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        content = findViewById(R.id.content)
        val toolbar = setupToolbar("Profil", back = isManager)
        toolbar.menu.add("Paramètres").apply {
            setIcon(R.drawable.ic_settings)
            setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
            setOnMenuItemClickListener { startActivity(Intent(this@ProfileActivity, SettingsActivity::class.java)); true }
        }
        if (!isManager) {
            findViewById<View>(R.id.bottom_nav_container).visibility = View.VISIBLE
            setupBottomNav(R.id.nav_profile)
        }
        // En-tête sombre : la marge du bas va à la barre d'onglets (employé) ou à la zone défilante (manager)
        darkSystemBars(findViewById(if (isManager) R.id.scroll_area else R.id.bottom_nav_container), toolbar)
        whiteToolbarIcons(toolbar)
    }

    override fun onResume() {
        super.onResume()
        load()
    }

    private fun load() {
        if (content.childCount == 0) showLoading()
        call({ Triple(Api.me(), Api.dashboard().getJSONObject("counts"), Api.activity(10)) },
            onError = { showError(it.message ?: "") { load() } }) { (user, counts, activity) ->
            showContent()
            content.removeAllViews()
            header(user)
            content.addSection("Statistiques")
            content.addPanel().fillStats(stats(user, counts), columns = 2)
            content.addSection("Historique d'activité", "Tout voir") {
                startActivity(Intent(this, HistoryActivity::class.java))
            }
            content.addPanel().fillRows(activity, R.layout.row_history, "Aucune activité") { row, entry -> bindHistory(row, entry) }
            logoutButton()
        }
    }

    private fun header(user: User) {
        val head = layoutInflater.inflate(R.layout.view_profile_header, content, false)
        head.findViewById<TextView>(R.id.profile_initials).text = user.initials
        head.findViewById<TextView>(R.id.profile_name).text = user.fullName
        head.findViewById<TextView>(R.id.profile_email).text = user.email
        head.findViewById<TextView>(R.id.profile_role).apply {
            text = user.roleLabel
            setTextColor(color(R.color.abyss))
            textSize = 12f
            setTypeface(typeface, android.graphics.Typeface.BOLD)
            setPadding(dp(12), dp(4), dp(12), dp(4))
            background = android.graphics.drawable.GradientDrawable().apply {
                cornerRadius = dp(12).toFloat()
                setColor(color(R.color.lagoon))
            }
        }
        content.addView(head)
        val info = content.addPanel().apply { (layoutParams as LinearLayout.LayoutParams).topMargin = dp(16) }
        info.addInfo("Fonction", user.jobTitle.ifEmpty { "—" })
        info.addInfo("Département", user.department.ifEmpty { "—" })
        info.addInfo("Membre depuis", formatDate(user.createdAt?.toLocalDate()))
        info.addInfo("Dernière connexion", formatDateTime(user.lastLoginAt))
    }

    private fun stats(user: User, c: JSONObject) = if (user.isManager) listOf(
        Stat("Projets actifs", "${c.getInt("active_projects")}"),
        Stat("Tâches suivies", "${c.getInt("total_tasks")}"),
        Stat("Terminées", "${c.getInt("done")}"),
        Stat("Avancement global", "${c.getInt("global_progress")} %"),
    ) else listOf(
        Stat("Tâches attribuées", "${c.getInt("assigned")}"),
        Stat("Terminées", "${c.getInt("done")}"),
        Stat("En retard", "${c.getInt("overdue")}", if (c.getInt("overdue") > 0) R.color.danger else null),
        Stat("Avancement moyen", "${c.getInt("progress_rate")} %"),
    )

    private fun logoutButton() {
        val button = Button(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle).apply {
            text = "Se déconnecter"
            setTextColor(getColor(R.color.danger))
            setOnClickListener {
                confirm("Se déconnecter", "Votre session sera fermée sur cet appareil.", "Se déconnecter") { logout() }
            }
        }
        content.addView(button, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
            setMargins(dp(16), dp(24), dp(16), 0)
        })
    }

    private fun logout() {
        Api.run({ Api.logout() }, {
            startActivity(Intent(this, LoginActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
        }, {})
    }
}
