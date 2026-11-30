package com.taskprogress.app.ui

import com.taskprogress.app.R
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale

// Mise en forme des dates (en français), des tailles de fichiers et des valeurs métier.

private val FRENCH = Locale.FRENCH
private val DAY = DateTimeFormatter.ofPattern("dd/MM/yyyy", FRENCH)
private val DAY_TIME = DateTimeFormatter.ofPattern("dd/MM/yyyy 'à' HH:mm", FRENCH)
private val SHORT = DateTimeFormatter.ofPattern("d MMM", FRENCH)
private val LONG = DateTimeFormatter.ofPattern("EEEE d MMMM", FRENCH)
private val API = DateTimeFormatter.ofPattern("yyyy-MM-dd")

fun formatDate(date: LocalDate?): String = date?.format(DAY) ?: "—"
fun formatDateTime(date: LocalDateTime?): String = date?.format(DAY_TIME) ?: "—"
fun formatLongToday(): String = LocalDate.now().format(LONG).replaceFirstChar { it.uppercase() }
fun toApiDate(date: LocalDate): String = date.format(API)

fun timeAgo(date: LocalDateTime?): String {
    if (date == null) return ""
    val diff = Duration.between(date, LocalDateTime.now())
    return when {
        diff.toMinutes() < 1 -> "à l'instant"
        diff.toMinutes() < 60 -> "il y a ${diff.toMinutes()} min"
        diff.toHours() < 24 -> "il y a ${diff.toHours()} h"
        diff.toDays() == 1L -> "hier"
        diff.toDays() < 7 -> "il y a ${diff.toDays()} j"
        else -> date.format(SHORT)
    }
}

fun daysUntil(date: LocalDate): Long = ChronoUnit.DAYS.between(LocalDate.now(), date)

fun dueLabel(due: LocalDate?, done: Boolean = false): String {
    if (due == null) return "—"
    if (done) return formatDate(due)
    val days = daysUntil(due)
    return when {
        days < 0 -> "En retard de ${-days} j"
        days == 0L -> "Aujourd'hui"
        days == 1L -> "Demain"
        else -> "Dans $days j"
    }
}

fun formatFileSize(bytes: Int): String = when {
    bytes < 1024 -> "$bytes o"
    bytes < 1024 * 1024 -> "${bytes / 1024} Ko"
    else -> String.format(FRENCH, "%.1f Mo", bytes / (1024.0 * 1024.0))
}

// ------------------------------------------------------------- Valeurs métier

val TASK_STATUSES = listOf("todo", "in_progress", "pending_review", "to_fix", "done")
val PRIORITIES = listOf("low", "medium", "high", "critical")
val PROJECT_STATUSES = listOf("planned", "active", "on_hold", "completed")

fun statusLabel(status: String) = when (status) {
    "todo" -> "À faire"
    "in_progress" -> "En cours"
    "pending_review" -> "En validation"
    "to_fix" -> "À corriger"
    "done" -> "Terminée"
    else -> status
}

fun statusColor(status: String) = when (status) {
    "todo" -> R.color.status_todo
    "in_progress" -> R.color.status_in_progress
    "pending_review" -> R.color.status_pending_review
    "to_fix" -> R.color.status_to_fix
    "done" -> R.color.status_done
    else -> R.color.ink_tertiary
}

fun priorityLabel(priority: String) = when (priority) {
    "low" -> "Basse"
    "medium" -> "Normale"
    "high" -> "Haute"
    "critical" -> "Critique"
    else -> priority
}

fun priorityColor(priority: String) = when (priority) {
    "critical" -> R.color.danger
    "high" -> R.color.status_pending_review
    "medium" -> R.color.ink_secondary
    else -> R.color.ink_tertiary
}

fun projectStatusLabel(status: String) = when (status) {
    "planned" -> "Planifié"
    "active" -> "Actif"
    "on_hold" -> "En pause"
    "completed" -> "Terminé"
    "archived" -> "Archivé"
    else -> status
}

fun projectStatusColor(status: String) = when (status) {
    "active" -> R.color.accent
    "planned" -> R.color.status_in_progress
    "on_hold" -> R.color.status_pending_review
    "completed" -> R.color.status_done
    else -> R.color.ink_tertiary
}

fun deliverableStatusLabel(status: String) = when (status) {
    "submitted" -> "En attente"
    "approved" -> "Validé"
    "rejected" -> "Refusé"
    "correction_requested" -> "Correction demandée"
    else -> status
}

fun deliverableStatusColor(status: String) = when (status) {
    "submitted" -> R.color.status_pending_review
    "approved" -> R.color.status_done
    "rejected", "correction_requested" -> R.color.danger
    else -> R.color.ink_tertiary
}

fun notificationIcon(type: String) = when (type) {
    "task_assigned" -> R.drawable.ic_person_add
    "task_updated" -> R.drawable.ic_edit
    "deadline_soon" -> R.drawable.ic_schedule
    "deadline_overdue" -> R.drawable.ic_error
    "deliverable_submitted" -> R.drawable.ic_upload
    "deliverable_approved" -> R.drawable.ic_check_circle
    "deliverable_rejected" -> R.drawable.ic_block
    "correction_requested" -> R.drawable.ic_replay
    "comment_added" -> R.drawable.ic_chat
    "project_added" -> R.drawable.ic_folder
    else -> R.drawable.ic_notifications
}

fun fileIcon(extension: String) = when (extension.lowercase()) {
    "png", "jpg", "jpeg" -> R.drawable.ic_image
    else -> R.drawable.ic_file
}

/** Valeur lisible d'un changement enregistré dans l'historique. */
fun historyValue(action: String, value: String): String = when (action) {
    "progress_changed" -> "$value %"
    "status_changed", "project_status_changed" ->
        if (value in TASK_STATUSES) statusLabel(value) else projectStatusLabel(value)
    "deliverable_reviewed" -> deliverableStatusLabel(value)
    "role_changed" -> if (value == "manager") "Manager" else "Employé"
    "user_status_changed" -> if (value == "active") "Actif" else "Inactif"
    else -> value
}
