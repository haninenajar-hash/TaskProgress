package com.taskprogress.app.data

import org.json.JSONObject
import java.time.LocalDateTime

data class Deliverable(
    val id: Int,
    val taskId: Int,
    val taskTitle: String,
    val projectName: String,
    val originalName: String,
    val mimeType: String,
    val sizeBytes: Int,
    val version: Int,
    val status: String,
    val note: String,
    val submittedAt: LocalDateTime?,
    val uploadedByName: String,
    val reviews: List<Review>,
) {
    val extension get() = originalName.substringAfterLast('.', "").uppercase()
    val isPending get() = status == "submitted"

    companion object {
        fun fromJson(json: JSONObject) = Deliverable(
            id = json.int("id"),
            taskId = json.int("task_id"),
            taskTitle = json.str("task_title"),
            projectName = json.str("project_name"),
            originalName = json.str("original_name"),
            mimeType = json.str("mime_type"),
            sizeBytes = json.int("size_bytes"),
            version = json.int("version"),
            status = json.str("status"),
            note = json.str("note"),
            submittedAt = json.dateTime("submitted_at"),
            uploadedByName = json.str("uploaded_by_name"),
            reviews = json.optJSONArray("reviews").mapObjects(Review::fromJson),
        )
    }
}

/** Décision du manager sur un livrable. */
data class Review(
    val decision: String,
    val comment: String,
    val reviewedAt: LocalDateTime?,
    val reviewerName: String,
) {
    companion object {
        fun fromJson(json: JSONObject) = Review(
            decision = json.str("decision"),
            comment = json.str("comment"),
            reviewedAt = json.dateTime("reviewed_at"),
            reviewerName = json.str("reviewer_name"),
        )
    }
}
