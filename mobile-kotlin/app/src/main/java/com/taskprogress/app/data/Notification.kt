package com.taskprogress.app.data

import org.json.JSONObject
import java.time.LocalDateTime

data class AppNotification(
    val id: Int,
    val type: String,
    val title: String,
    val message: String,
    val taskId: Int?,
    val projectId: Int?,
    val isRead: Boolean,
    val createdAt: LocalDateTime?,
) {
    companion object {
        fun fromJson(json: JSONObject) = AppNotification(
            id = json.int("id"),
            type = json.str("type"),
            title = json.str("title"),
            message = json.str("message"),
            taskId = json.intOrNull("task_id"),
            projectId = json.intOrNull("project_id"),
            isRead = json.bool("is_read"),
            createdAt = json.dateTime("created_at"),
        )
    }
}

/** Ligne de l'historique d'activité (traçabilité). */
data class HistoryEntry(
    val action: String,
    val oldValue: String?,
    val newValue: String?,
    val details: String,
    val createdAt: LocalDateTime?,
    val actorName: String,
    val projectName: String,
) {
    companion object {
        fun fromJson(json: JSONObject) = HistoryEntry(
            action = json.str("action"),
            oldValue = if (json.isNull("old_value")) null else json.str("old_value"),
            newValue = if (json.isNull("new_value")) null else json.str("new_value"),
            details = json.str("details"),
            createdAt = json.dateTime("created_at"),
            actorName = json.str("actor_name"),
            projectName = json.str("project_name"),
        )
    }
}
