package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.MenuItem
import com.taskprogress.app.data.Api
import com.taskprogress.app.ui.ListScreen
import com.taskprogress.app.ui.UserAdapter

/** Gestion de l'équipe (manager) : comptes, fonctions, départements et charge de travail. */
class TeamActivity : ListScreen() {

    private var filter = "all"
    private var search = ""

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_list)
        val toolbar = setupToolbar("Équipe", back = false)
        toolbar.menu.add("Rôles et autorisations").apply {
            setIcon(R.drawable.ic_shield)
            setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
            setOnMenuItemClickListener { startActivity(Intent(this@TeamActivity, RolesActivity::class.java)); true }
        }
        toolbar.menu.add("Nouveau compte").apply {
            setIcon(R.drawable.ic_person_add)
            setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
            setOnMenuItemClickListener { startActivity(Intent(this@TeamActivity, EmployeeFormActivity::class.java)); true }
        }
        showTabBar(R.id.nav_team)
        addSearch("Nom, e-mail ou département") {
            search = it
            load()
        }
        addChips(listOf("all" to "Tous", "employee" to "Employés", "manager" to "Managers", "inactive" to "Désactivés"), filter) {
            filter = it
            load()
        }
    }

    override fun onResume() {
        super.onResume()
        load()
    }

    private fun load() {
        showLoading()
        val role = filter.takeIf { it == "employee" || it == "manager" }
        val status = if (filter == "inactive") "inactive" else null
        call({ Api.users(role, status, search) }, onError = { showError(it.message ?: "") { load() } }) { users ->
            list.adapter = UserAdapter(this, users)
            list.setOnItemClickListener { _, _, position, _ ->
                startActivity(Intent(this, EmployeeFormActivity::class.java).putExtra("userId", users[position].id))
            }
            showList(users.size, "Aucun compte", "Aucun compte ne correspond à la recherche.")
        }
    }
}
