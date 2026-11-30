package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.AppNotification
import com.taskprogress.app.ui.ListScreen
import com.taskprogress.app.ui.NotificationAdapter

/** Notifications : onglet de l'employé, écran ouvert depuis la cloche pour le manager. */
class NotificationsActivity : ListScreen() {

    private var unread = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_list)
        val toolbar = setupToolbar("Notifications", back = isManager)
        toolbar.menu.add("Tout marquer comme lu").setOnMenuItemClickListener {
            call({ Api.markAllRead() }) { load() }
            true
        }
        if (!isManager) showTabBar(R.id.nav_notifications)
    }

    override fun onResume() {
        super.onResume()
        load()
    }

    private fun load() {
        showLoading()
        call({ Api.notifications() }, onError = { showError(it.message ?: "") { load() } }) { (items, count) ->
            unread = count
            findViewById<com.google.android.material.appbar.MaterialToolbar>(R.id.toolbar).subtitle =
                if (count == 0) "Tout est lu" else "$count non lue(s)"
            list.adapter = NotificationAdapter(this, items)
            list.setOnItemClickListener { _, _, position, _ -> open(items[position]) }
            showList(items.size, "Aucune notification",
                "Attributions, échéances et décisions sur vos livrables apparaîtront ici.")
            if (!isManager) refreshTabBadge()
        }
    }

    /** Marque comme lue puis ouvre la tâche ou le projet concerné. */
    private fun open(n: AppNotification) {
        if (!n.isRead) call({ Api.markRead(n.id) }, onError = {}) {}
        when {
            n.taskId != null -> startActivity(Intent(this, TaskDetailActivity::class.java).putExtra("taskId", n.taskId))
            n.projectId != null -> startActivity(Intent(this, ProjectDetailActivity::class.java).putExtra("projectId", n.projectId))
            else -> load()
        }
    }
}
