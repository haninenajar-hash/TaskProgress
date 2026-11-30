package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.MenuItem
import com.google.android.material.appbar.MaterialToolbar
import com.taskprogress.app.data.Api
import com.taskprogress.app.ui.ListScreen
import com.taskprogress.app.ui.TASK_STATUSES
import com.taskprogress.app.ui.TaskAdapter
import com.taskprogress.app.ui.statusLabel

/**
 * Tâches : toutes celles des projets du manager, ou celles attribuées à l'employé.
 * Ouvert depuis un indicateur du tableau de bord, l'écran reçoit un filtre et un bouton retour.
 */
class TasksActivity : ListScreen() {

    private var filter = "all"
    private var search = ""
    private val standalone by lazy { intent.getBooleanExtra("standalone", false) }
    private lateinit var toolbar: MaterialToolbar

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_list)
        filter = intent.getStringExtra("filter") ?: "all"
        toolbar = setupToolbar(if (isManager) "Tâches" else "Mes tâches", back = standalone)
        if (isManager) {
            toolbar.menu.add("Nouvelle tâche").apply {
                setIcon(R.drawable.ic_add)
                setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
                setOnMenuItemClickListener { startActivity(Intent(this@TasksActivity, TaskFormActivity::class.java)); true }
            }
            addNotificationBell(toolbar)
        }
        if (!standalone) showTabBar(R.id.nav_tasks)
        addSearch("Rechercher une tâche") {
            search = it
            load()
        }
        addChips(listOf("all" to "Toutes") + TASK_STATUSES.map { it to statusLabel(it) } + listOf("overdue" to "En retard"), filter) {
            filter = it
            load()
        }
    }

    override fun onResume() {
        super.onResume()
        load()
        if (isManager) refreshBell(toolbar) else if (!standalone) refreshTabBadge()
    }

    private fun load() {
        showLoading()
        val status = if (filter in TASK_STATUSES) filter else null
        call({ Api.tasks(status, filter == "overdue", search) }, onError = { showError(it.message ?: "") { load() } }) { tasks ->
            list.adapter = TaskAdapter(this, tasks, showAssignee = isManager)
            list.setOnItemClickListener { _, _, position, _ ->
                startActivity(Intent(this, TaskDetailActivity::class.java).putExtra("taskId", tasks[position].id))
            }
            showList(tasks.size, "Aucune tâche",
                if (filter == "all" && search.isEmpty()) {
                    if (isManager) "Créez une tâche depuis un projet ou avec le bouton +." else "Aucune tâche ne vous est attribuée."
                } else "Aucune tâche ne correspond à ce filtre.")
        }
    }
}
