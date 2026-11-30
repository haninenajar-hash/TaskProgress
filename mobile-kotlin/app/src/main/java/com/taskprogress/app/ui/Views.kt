package com.taskprogress.app.ui

import android.content.Context
import android.graphics.drawable.GradientDrawable
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.content.ContextCompat
import com.taskprogress.app.R
import com.taskprogress.app.data.HistoryEntry
import com.taskprogress.app.data.Project
import com.taskprogress.app.data.Task

// Petites fonctions d'affichage réutilisées par plusieurs écrans.

fun Context.color(res: Int) = ContextCompat.getColor(this, res)

fun Context.dp(value: Int) = (value * resources.displayMetrics.density).toInt()

/** Étiquette de statut : pastille + libellé sur un fond très léger de la même couleur. */
fun TextView.asTag(label: String, colorRes: Int) {
    val c = context.color(colorRes)
    text = "●  $label"
    setTextColor(c)
    textSize = 11.5f
    setTypeface(typeface, android.graphics.Typeface.BOLD)
    setPadding(context.dp(9), context.dp(4), context.dp(11), context.dp(4))
    background = GradientDrawable().apply {
        cornerRadius = context.dp(12).toFloat()
        setColor((c and 0x00FFFFFF) or 0x1F000000)
    }
}

/** Barre d'avancement + pourcentage. */
fun setProgress(bar: ProgressBar, label: TextView?, value: Int, colorRes: Int? = null) {
    bar.progress = value.coerceIn(0, 100)
    val res = colorRes ?: if (value >= 100) R.color.status_done else R.color.accent
    bar.progressTintList = android.content.res.ColorStateList.valueOf(bar.context.color(res))
    label?.text = "$value %"
}

fun inflate(parent: ViewGroup, layout: Int): View = LayoutInflater.from(parent.context).inflate(layout, parent, false)

/**
 * Remplit un conteneur avec une ligne par élément, séparées par un trait fin.
 * Si la liste est vide, affiche [emptyText] (utile dans les écrans de détail, à l'intérieur d'un ScrollView).
 */
fun <T> LinearLayout.fillRows(items: List<T>, layout: Int, emptyText: String, bind: (View, T) -> Unit) {
    removeAllViews()
    if (items.isEmpty()) {
        addView(TextView(context).apply {
            text = emptyText
            setTextColor(context.color(R.color.ink_tertiary))
            textSize = 13.5f
            setPadding(context.dp(16), context.dp(18), context.dp(16), context.dp(18))
        })
        return
    }
    items.forEachIndexed { index, item ->
        if (index > 0) addView(divider(context))
        val row = inflate(this, layout)
        bind(row, item)
        addView(row)
    }
}

fun divider(context: Context) = View(context).apply {
    layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1)
    setBackgroundColor(context.color(R.color.line))
}

/** Ligne générique (row_item) : titre, sous-titre, valeur à droite, initiales ou icône. */
fun bindItem(view: View, title: String, subtitle: String, trailing: String = "", initials: String? = null, icon: Int? = null) {
    view.findViewById<TextView>(R.id.item_title).text = title
    view.findViewById<TextView>(R.id.item_subtitle).apply { text = subtitle; visibility = if (subtitle.isEmpty()) View.GONE else View.VISIBLE }
    view.findViewById<TextView>(R.id.item_trailing).text = trailing
    view.findViewById<TextView>(R.id.item_avatar).apply { text = initials ?: ""; visibility = if (initials != null) View.VISIBLE else View.GONE }
    view.findViewById<ImageView>(R.id.item_icon).apply {
        if (icon != null) setImageResource(icon)
        visibility = if (icon != null) View.VISIBLE else View.GONE
    }
}

fun bindTask(view: View, task: Task, showProject: Boolean = true, showAssignee: Boolean = false) {
    val context = view.context
    view.findViewById<TextView>(R.id.task_title).text = task.title
    view.findViewById<TextView>(R.id.task_due).apply {
        text = dueLabel(task.dueDate, task.isDone)
        setTextColor(context.color(if (task.isOverdue) R.color.danger else R.color.ink_secondary))
    }
    val meta = listOfNotNull(
        task.projectName.takeIf { showProject },
        (task.assigneeName.ifEmpty { "Non attribuée" }).takeIf { showAssignee },
    ).joinToString("  ·  ")
    view.findViewById<TextView>(R.id.task_meta).apply { text = meta; visibility = if (meta.isEmpty()) View.GONE else View.VISIBLE }
    view.findViewById<TextView>(R.id.task_status).asTag(statusLabel(task.status), statusColor(task.status))
    view.findViewById<TextView>(R.id.task_priority).apply {
        text = priorityLabel(task.priority)
        setTextColor(context.color(priorityColor(task.priority)))
    }
    setProgress(view.findViewById(R.id.task_progress), view.findViewById(R.id.task_progress_text), task.progress)
}

fun bindProject(view: View, project: Project) {
    view.findViewById<TextView>(R.id.project_name).text = project.name
    view.findViewById<TextView>(R.id.project_status).asTag(projectStatusLabel(project.status), projectStatusColor(project.status))
    view.findViewById<TextView>(R.id.project_dates).text =
        "${formatDate(project.startDate)} → ${formatDate(project.endDate)}  ·  ${project.managerName}"
    setProgress(view.findViewById(R.id.project_progress), view.findViewById(R.id.project_progress_text), project.progress)
    var counts = "${project.doneCount}/${project.tasksCount} tâches  ·  ${project.membersCount} membres"
    if (project.overdueCount > 0) counts += "  ·  ${project.overdueCount} en retard"
    view.findViewById<TextView>(R.id.project_counts).text = counts
}

fun bindHistory(view: View, entry: HistoryEntry, showProject: Boolean = true) {
    view.findViewById<TextView>(R.id.history_details).text = entry.details.ifEmpty { entry.action }
    val change = view.findViewById<TextView>(R.id.history_change)
    if (entry.oldValue != null && entry.newValue != null) {
        change.text = "${historyValue(entry.action, entry.oldValue)} → ${historyValue(entry.action, entry.newValue)}"
        change.visibility = View.VISIBLE
    } else {
        change.visibility = View.GONE
    }
    view.findViewById<TextView>(R.id.history_meta).text = listOfNotNull(
        entry.actorName.ifEmpty { null },
        entry.projectName.takeIf { showProject && it.isNotEmpty() },
        timeAgo(entry.createdAt),
    ).joinToString("  ·  ")
}

fun bindMeter(view: View, title: String, subtitle: String, value: String, ratio: Double, colorRes: Int) {
    view.findViewById<TextView>(R.id.meter_title).text = title
    view.findViewById<TextView>(R.id.meter_subtitle).text = subtitle
    view.findViewById<TextView>(R.id.meter_value).text = value
    setProgress(view.findViewById(R.id.meter_bar), null, (ratio * 100).toInt(), colorRes)
}

/** Titre de section (petites capitales) avec un bouton d'action facultatif. */
fun LinearLayout.addSection(title: String, actionLabel: String? = null, action: (() -> Unit)? = null) {
    val header = inflate(this, R.layout.view_section_header)
    header.findViewById<TextView>(R.id.section_title).text = title
    if (actionLabel != null && action != null) {
        header.findViewById<android.widget.Button>(R.id.section_action).apply {
            text = actionLabel
            visibility = View.VISIBLE
            setOnClickListener { action() }
        }
    }
    addView(header)
}

/** Bloc blanc à bordure fine ajouté au conteneur ; retourne le bloc pour y ajouter des lignes. */
fun LinearLayout.addPanel(padding: Int = 0): LinearLayout {
    val panel = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setBackgroundResource(R.drawable.bg_panel)
        val p = context.dp(padding)
        setPadding(p, p, p, p)
        layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            marginStart = context.dp(16)
            marginEnd = context.dp(16)
        }
    }
    addView(panel)
    return panel
}

/** Texte simple (paragraphe) ajouté au conteneur. */
fun LinearLayout.addText(text: String, styleSmall: Boolean = false): TextView {
    val view = TextView(context).apply {
        this.text = text
        textSize = if (styleSmall) 12.5f else 14f
        setTextColor(context.color(if (styleSmall) R.color.ink_secondary else R.color.ink))
        setLineSpacing(0f, 1.15f)
    }
    addView(view)
    return view
}

/** Ajoute une ligne « libellé : valeur » dans un conteneur. */
fun LinearLayout.addInfo(label: String, value: String, valueColor: Int? = null) {
    val row = inflate(this, R.layout.row_info)
    row.findViewById<TextView>(R.id.info_label).text = label
    row.findViewById<TextView>(R.id.info_value).apply {
        text = value
        if (valueColor != null) setTextColor(context.color(valueColor))
    }
    addView(row)
}

/** Grille d'indicateurs : une petite carte par valeur. */
data class Stat(val label: String, val value: String, val colorRes: Int? = null, val onClick: (() -> Unit)? = null)

fun LinearLayout.fillStats(stats: List<Stat>, columns: Int) {
    removeAllViews()
    background = null
    setPadding(0, 0, 0, 0)
    stats.chunked(columns).forEachIndexed { rowIndex, rowStats ->
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                .apply { if (rowIndex > 0) topMargin = context.dp(10) }
        }
        rowStats.forEachIndexed { i, stat ->
            val cell = inflate(row, R.layout.view_stat)
            cell.setBackgroundResource(R.drawable.bg_card_ripple)
            if (i > 0) (cell.layoutParams as LinearLayout.LayoutParams).marginStart = context.dp(10)
            cell.findViewById<TextView>(R.id.stat_value).apply {
                text = stat.value
                setTextColor(context.color(stat.colorRes ?: R.color.ink))
            }
            cell.findViewById<TextView>(R.id.stat_label).text = stat.label
            stat.onClick?.let { action -> cell.setOnClickListener { action() } }
            row.addView(cell)
        }
        addView(row)
    }
}
