package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.MenuItem
import com.google.android.material.appbar.MaterialToolbar
import com.taskprogress.app.data.Api
import com.taskprogress.app.ui.ListScreen
import com.taskprogress.app.ui.ProjectAdapter

/** Projets dirigés (manager) ou projets dont l'employé est membre. */
class ProjectsActivity : ListScreen() {

    private var filter = "current"
    private lateinit var toolbar: MaterialToolbar

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_list)
        toolbar = setupToolbar("Projets", back = false)
        if (isManager) {
            toolbar.menu.add("Nouveau projet").apply {
                setIcon(R.drawable.ic_add)
                setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
                setOnMenuItemClickListener { startActivity(Intent(this@ProjectsActivity, ProjectFormActivity::class.java)); true }
            }
            addNotificationBell(toolbar)
        }
        showTabBar(R.id.nav_projects)
        addSegments(listOf("current" to "En cours", "archived" to "Archivés"), filter) {
            filter = it
            load()
        }
    }

    override fun onResume() {
        super.onResume()
        load()
        if (isManager) refreshBell(toolbar) else refreshTabBadge()
    }

    private fun load() {
        showLoading()
        call({ Api.projects(filter) }, onError = { showError(it.message ?: "") { load() } }) { projects ->
            list.adapter = ProjectAdapter(this, projects)
            list.setOnItemClickListener { _, _, position, _ ->
                startActivity(Intent(this, ProjectDetailActivity::class.java).putExtra("projectId", projects[position].id))
            }
            showList(projects.size,
                if (filter == "archived") "Aucun projet archivé" else "Aucun projet en cours",
                when {
                    filter == "archived" -> ""
                    isManager -> "Créez un projet avec le bouton +."
                    else -> "Vous verrez ici les projets auxquels votre manager vous ajoute."
                })
        }
    }
}
