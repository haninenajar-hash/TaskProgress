package com.taskprogress.app

import android.os.Bundle
import android.view.View
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.TextView
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.Role
import com.taskprogress.app.data.Session
import com.taskprogress.app.data.User
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.addText
import com.taskprogress.app.ui.bindItem
import com.taskprogress.app.ui.dp
import com.taskprogress.app.ui.fillRows

/** Rôles, autorisations associées et changement du rôle d'un compte. */
class RolesActivity : BaseActivity() {

    private lateinit var content: LinearLayout

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        content = findViewById(R.id.content)
        setupToolbar("Rôles et autorisations")
        load()
    }

    private fun load() {
        showLoading()
        call({ Api.roles() to Api.users(null, "active", null) }, onError = { showError(it.message ?: "") { load() } }) { (roles, users) ->
            showContent()
            content.removeAllViews()
            content.addText("Les autorisations sont vérifiées par le serveur à chaque requête : masquer ou afficher " +
                "un bouton ne donne aucun droit supplémentaire.", styleSmall = true).setPadding(dp(16), dp(16), dp(16), 0)
            roles.forEach { role -> section(role, users.filter { it.role == role.code }) }
        }
    }

    private fun section(role: Role, members: List<User>) {
        content.addSection("${role.label} · ${role.usersCount} compte(s)")
        val panel = content.addPanel()
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(16), dp(16), dp(12))
        }
        box.addText(role.description)
        role.permissions.forEach { permission ->
            box.addView(TextView(this).apply {
                text = permission
                textSize = 12.5f
                setCompoundDrawablesRelativeWithIntrinsicBounds(R.drawable.ic_check, 0, 0, 0)
                compoundDrawablePadding = dp(8)
                compoundDrawableTintList = android.content.res.ColorStateList.valueOf(getColor(R.color.accent))
                setPadding(0, dp(6), 0, 0)
            })
        }
        panel.addView(box)
        panel.addView(com.taskprogress.app.ui.divider(this))
        val rows = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        panel.addView(rows)
        rows.fillRows(members, R.layout.row_item, "Aucun compte actif") { row, user ->
            val self = user.id == Session.user?.id
            bindItem(row, user.fullName, user.email, if (self) "Vous" else "", initials = user.initials)
            if (!self) row.findViewById<ImageButton>(R.id.item_action).apply {
                visibility = View.VISIBLE
                setImageResource(R.drawable.ic_edit)
                contentDescription = if (user.isManager) "Passer ${user.fullName} employé" else "Passer ${user.fullName} manager"
                setOnClickListener { changeRole(user) }
            }
        }
    }

    private fun changeRole(user: User) {
        val newRole = if (user.isManager) "employee" else "manager"
        val label = if (newRole == "manager") "Manager" else "Employé"
        confirm("Changer le rôle", "${user.fullName} deviendra $label. Ses autorisations seront modifiées immédiatement.", "Changer") {
            call({ Api.updateUser(user.id, org.json.JSONObject().put("role", newRole)) }) {
                toast("Rôle de ${user.fullName} modifié.")
                load()
            }
        }
    }
}
