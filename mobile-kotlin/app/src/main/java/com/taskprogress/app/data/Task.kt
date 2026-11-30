package com.taskprogress.app.data

import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalDateTime

data class Task(
    val id: Int,
    val projectId: Int,
    val projectName: String,
    val projectStatus: String,
    val assigneeId: Int?,
    val assigneeName: String,
    val createdByName: String,
    val title: String,
    val description: String,
    val priority: String,
    val status: String,
    val progress: Int,
    val expectedDeliverables: String,
    val createdAt: LocalDateTime?,
    val startDate: LocalDate?,
    val dueDate: LocalDate?,
    val completedAt: LocalDateTime?,
    val isOverdue: Boolean,
    val comments: List<Comment>,
    val deliverables: List<Deliverable>,
    val history: List<HistoryEntry>,
) {
    val isDone get() = status == "done"
    val isArchived get() = projectStatus == "archived"

    companion object {
        fun fromJson(json: JSONObject) = Task(
            id = json.int("id"),
            projectId = json.int("project_id"),
            projectName = json.str("project_name"),
            projectStatus = json.str("project_status"),
            assigneeId = json.intOrNull("assignee_id"),
            assigneeName = json.str("assignee_name"),
            createdByName = json.str("created_by_name"),
            title = json.str("title"),
            description = json.str("description"),
            priority = json.str("priority"),
            status = json.str("status"),
            progress = json.int("progress"),
            expectedDeliverables = json.str("expected_deliverables"),
            createdAt = json.dateTime("created_at"),
            startDate = json.date("start_date"),
            dueDate = json.date("due_date"),
            completedAt = json.dateTime("completed_at"),
            isOverdue = json.bool("is_overdue"),
            comments = json.optJSONArray("comments").mapObjects(Comment::fromJson),
            deliverables = json.optJSONArray("deliverables").mapObjects(Deliverable::fromJson),
            history = json.optJSONArray("history").mapObjects(HistoryEntry::fromJson),
        )
    }
}

data class Comment(
    val authorName: String,
    val authorRole: String,
    val body: String,
    val createdAt: LocalDateTime?,
) {
    companion object {
        fun fromJson(json: JSONObject) = Comment(
            authorName = json.str("author_name"),
            authorRole = json.str("author_role"),
            body = json.str("body"),
            createdAt = json.dateTime("created_at"),
        )
    }
}
