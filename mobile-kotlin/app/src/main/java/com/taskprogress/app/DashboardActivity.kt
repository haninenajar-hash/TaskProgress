package com.taskprogress.app

import android.content.Intent
import android.os.Bundle
import android.view.MenuItem
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.material.appbar.MaterialToolbar
import com.google.android.material.progressindicator.CircularProgressIndicator
import com.taskprogress.app.data.Api
import com.taskprogress.app.data.HistoryEntry
import com.taskprogress.app.data.Session
import com.taskprogress.app.data.Task
import com.taskprogress.app.data.dateTime
import com.taskprogress.app.data.mapObjects
import com.taskprogress.app.data.objects
import com.taskprogress.app.data.str
import com.taskprogress.app.ui.BaseActivity
import com.taskprogress.app.ui.Stat
import com.taskprogress.app.ui.TASK_STATUSES
import com.taskprogress.app.ui.addPanel
import com.taskprogress.app.ui.addSection
import com.taskprogress.app.ui.bindHistory
import com.taskprogress.app.ui.bindItem
import com.taskprogress.app.ui.bindMeter
import com.taskprogress.app.ui.bindTask
import com.taskprogress.app.ui.color
import com.taskprogress.app.ui.dp
import com.taskprogress.app.ui.fillRows
import com.taskprogress.app.ui.fillStats
import com.taskprogress.app.ui.formatDate
import com.taskprogress.app.ui.formatLongToday
import com.taskprogress.app.ui.inflate
import com.taskprogress.app.ui.statusColor
import com.taskprogress.app.ui.statusLabel
import com.taskprogress.app.ui.timeAgo
import org.json.JSONObject

/** Tableau de bord : indicateurs calculés par l'API à partir des données réelles de la base. */
class DashboardActivity : BaseActivity() {

    private lateinit var content: LinearLayout
    private lateinit var toolbar: MaterialToolbar

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_scroll)
        content = findViewById(R.id.content)
        toolbar = setupToolbar("", back = false)
        if (isManager) {
            addNotificationBell(toolbar)
            toolbar.menu.add("Mon profil").apply {
                setIcon(R.drawable.ic_person)
                setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
                setOnMenuItemClickListener { startActivity(Intent(this@DashboardActivity, ProfileActivity::class.java)); true }
            }
        }
        val nav = findViewById<View>(R.id.bottom_nav_container)
        nav.visibility = View.VISIBLE
        setupBottomNav(R.id.nav_home)
        darkSystemBars(nav, toolbar)
        whiteToolbarIcons(toolbar)
        // Employé : aucune action dans la barre du haut, l'en-tête sombre suffit
        if (!isManager) toolbar.visibility = View.GONE
    }

    override fun onResume() {
        super.onResume()
        load()
        if (isManager) refreshBell(toolbar) else refreshTabBadge()
    }

    private fun load() {
        if (content.childCount == 0) showLoading()
        call({ Api.dashboard() }, onError = { error ->
            if (content.childCount == 0) showError(error.message ?: "") { load() } else toast(error.message ?: "")
        }) { data ->
            showContent()
            content.removeAllViews()
            if (isManager) buildManager(data) else buildEmployee(data)
        }
    }

    /** En-tête sombre : date, salutation et carte d'avancement avec anneau. */
    private fun header(progress: Int, title: String, line1: String, line2: String) {
        val head = inflate(content, R.layout.view_dashboard_header)
        head.findViewById<TextView>(R.id.header_date).text = formatLongToday()
        head.findViewById<TextView>(R.id.header_title).text = "Bonjour, ${Session.user?.firstName ?: ""}"
        head.findViewById<CircularProgressIndicator>(R.id.hero_progress).setProgressCompat(progress.coerceIn(0, 100), false)
        head.findViewById<TextView>(R.id.hero_percent).text = "$progress %"
        head.findViewById<TextView>(R.id.hero_title).text = title
        head.findViewById<TextView>(R.id.hero_line1).text = line1
        head.findViewById<TextView>(R.id.hero_line2).text = line2
        content.addView(head)
    }

    /** Conteneur de la grille d'indicateurs, sous l'en-tête. */
    private fun statsGrid(): LinearLayout = content.addPanel().apply {
        (layoutParams as LinearLayout.LayoutParams).topMargin = dp(16)
    }

    private fun openTasks(filter: String) =
        startActivity(Intent(this, TasksActivity::class.java).putExtra("filter", filter).putExtra("standalone", true))

    private fun openTask(id: Int) = startActivity(Intent(this, TaskDetailActivity::class.java).putExtra("taskId", id))

    // ------------------------------------------------------------- Employé

    private fun buildEmployee(data: JSONObject) {
        val counts = data.getJSONObject("counts")
        val overdue = counts.getInt("overdue")
        header(counts.getInt("progress_rate"), "Mon avancement",
            "${counts.getInt("done")} terminée(s) sur ${counts.getInt("assigned")}",
            "${counts.getInt("pending_review")} en attente de validation · ${counts.getInt("todo")} à faire")
        statsGrid().fillStats(listOf(
            Stat("Tâches attribuées", "${counts.getInt("assigned")}") { openTasks("all") },
            Stat("En cours", "${counts.getInt("in_progress")}") { openTasks("in_progress") },
            Stat("Terminées", "${counts.getInt("done")}") { openTasks("done") },
            Stat("En retard", "$overdue", if (overdue > 0) R.color.danger else null) { openTasks("overdue") },
        ), columns = 2)

        content.addSection("Prochaines échéances", "Mes tâches") { openTasks("all") }
        val upcoming = data.getJSONArray("upcoming").mapObjects(Task::fromJson)
        content.addPanel().fillRows(upcoming, R.layout.row_task, "Aucune échéance à venir") { row, task ->
            bindTask(row, task)
            row.setOnClickListener { openTask(task.id) }
        }

        content.addSection("Livrables en attente de validation")
        val pending = data.getJSONArray("pending_deliverables").objects()
        content.addPanel().fillRows(pending, R.layout.row_item, "Aucun livrable en attente") { row, d ->
            bindItem(row, d.getString("original_name"),
                "${d.getString("task_title")}  ·  v${d.getInt("version")}  ·  ${timeAgo(d.dateTime("submitted_at"))}",
                icon = R.drawable.ic_file)
            row.setOnClickListener { openTask(d.getInt("task_id")) }
        }

        content.addSection("Activité récente", "Historique") {
            startActivity(Intent(this, HistoryActivity::class.java))
        }
        val activity = data.getJSONArray("activity").mapObjects(HistoryEntry::fromJson)
        content.addPanel().fillRows(activity, R.layout.row_history, "Aucune activité pour le moment") { row, entry ->
            bindHistory(row, entry)
        }
    }

    // ------------------------------------------------------------- Manager

    private fun buildManager(data: JSONObject) {
        val counts = data.getJSONObject("counts")
        val overdue = counts.getInt("overdue")
        val toReview = counts.getInt("pending_deliverables")
        header(counts.getInt("global_progress"), "Avancement global",
            "${counts.getInt("active_projects")} projets actifs · ${counts.getInt("total_tasks")} tâches",
            "$overdue en retard · $toReview livrable(s) à valider")
        statsGrid().fillStats(listOf(
            Stat("Projets actifs", "${counts.getInt("active_projects")}") { startActivity(Intent(this, ProjectsActivity::class.java)) },
            Stat("Tâches", "${counts.getInt("total_tasks")}") { openTasks("all") },
            Stat("Terminées", "${counts.getInt("done")}", R.color.status_done) { openTasks("done") },
            Stat("En cours", "${counts.getInt("in_progress")}") { openTasks("in_progress") },
            Stat("En retard", "$overdue", if (overdue > 0) R.color.danger else null) { openTasks("overdue") },
            Stat("À valider", "$toReview", if (toReview > 0) R.color.status_pending_review else null) {
                startActivity(Intent(this, DeliverablesActivity::class.java))
            },
        ), columns = 3)

        content.addSection("Répartition des tâches par statut")
        statusDistribution(data.getJSONObject("by_status"))

        content.addSection("Avancement par projet")
        val projects = data.getJSONArray("projects").objects()
        content.addPanel().fillRows(projects, R.layout.row_meter, "Aucun projet en cours") { row, p ->
            val late = p.getInt("overdue")
            bindMeter(row, p.getString("name"),
                "${p.getInt("done")}/${p.getInt("tasks")} tâches terminées" + (if (late > 0) "  ·  $late en retard" else "") +
                    "  ·  fin ${formatDate(java.time.LocalDate.parse(p.getString("end_date")))}",
                "${p.getInt("progress")} %", p.getInt("progress") / 100.0,
                if (late > 0) R.color.status_pending_review else R.color.accent)
            row.setOnClickListener {
                startActivity(Intent(this, ProjectDetailActivity::class.java).putExtra("projectId", p.getInt("id")))
            }
        }

        content.addSection("Charge de travail par employé")
        val workload = data.getJSONArray("workload").objects()
        val maxOpen = (workload.maxOfOrNull { it.getInt("open_tasks") } ?: 1).coerceAtLeast(1)
        content.addPanel().fillRows(workload, R.layout.row_meter, "Aucune tâche attribuée") { row, w ->
            val late = w.getInt("overdue")
            bindMeter(row, w.getString("name"),
                "${w.getString("job_title")}  ·  ${w.getInt("done")} terminée(s)" + if (late > 0) "  ·  $late en retard" else "",
                "${w.getInt("open_tasks")} ouverte(s)", w.getInt("open_tasks").toDouble() / maxOpen,
                if (late > 0) R.color.danger else R.color.status_in_progress)
            row.setOnClickListener {
                startActivity(Intent(this, EmployeeFormActivity::class.java).putExtra("userId", w.getInt("id")))
            }
        }

        content.addSection("Tâches en retard")
        val late = data.getJSONArray("overdue_tasks").objects()
        content.addPanel().fillRows(late, R.layout.row_item, "Aucune tâche en retard") { row, t ->
            bindItem(row, t.getString("title"),
                "${t.getString("project_name")}  ·  ${t.str("assignee_name").ifEmpty { "Non attribuée" }}  ·  ${t.getInt("progress")} %",
                "+${t.getInt("days_late")} j")
            row.findViewById<TextView>(R.id.item_trailing).setTextColor(color(R.color.danger))
            row.setOnClickListener { openTask(t.getInt("id")) }
        }
    }

    // ------------------------------------------------------------- Blocs graphiques

    /** Barre segmentée par statut + légende chiffrée. */
    private fun statusDistribution(byStatus: JSONObject) {
        val panel = content.addPanel(padding = 16)
        val counts = TASK_STATUSES.associateWith { byStatus.optInt(it, 0) }
        val total = counts.values.sum()
        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(12))
            setBackgroundColor(color(R.color.surface_muted))
            clipToOutline = true
            background = android.graphics.drawable.GradientDrawable().apply {
                cornerRadius = dp(6).toFloat()
                setColor(color(R.color.surface_muted))
            }
        }
        counts.filterValues { it > 0 }.forEach { (status, count) ->
            bar.addView(View(this).apply {
                layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.MATCH_PARENT, count.toFloat())
                setBackgroundColor(color(statusColor(status)))
            })
        }
        panel.addView(bar)
        counts.forEach { (status, count) ->
            val row = inflate(panel, R.layout.row_legend)
            row.findViewById<View>(R.id.legend_color).setBackgroundColor(color(statusColor(status)))
            row.findViewById<TextView>(R.id.legend_label).text = statusLabel(status)
            row.findViewById<TextView>(R.id.legend_count).text = "$count"
            row.findViewById<TextView>(R.id.legend_percent).text = if (total == 0) "0 %" else "${count * 100 / total} %"
            panel.addView(row)
        }
    }
}
