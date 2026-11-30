package com.taskprogress.app.data

import org.json.JSONObject
import java.time.LocalDateTime

data class User(
    val id: Int,
    val firstName: String,
    val lastName: String,
    val email: String,
    val jobTitle: String,
    val department: String,
    val role: String,          // "manager" ou "employee"
    val roleLabel: String,
    val status: String,        // "active" ou "inactive"
    val createdAt: LocalDateTime?,
    val lastLoginAt: LocalDateTime?,
    val openTasks: Int,
    val overdueTasks: Int,
) {
    val fullName get() = "$firstName $lastName"
    val initials get() = "${firstName.take(1)}${lastName.take(1)}".uppercase()
    val isManager get() = role == "manager"
    val isActive get() = status == "active"

    companion object {
        fun fromJson(json: JSONObject) = User(
            id = json.int("id"),
            firstName = json.str("first_name"),
            lastName = json.str("last_name"),
            email = json.str("email"),
            jobTitle = json.str("job_title"),
            department = json.str("department"),
            role = json.str("role"),
            roleLabel = json.str("role_label"),
            status = json.str("status"),
            createdAt = json.dateTime("created_at"),
            lastLoginAt = json.dateTime("last_login_at"),
            openTasks = json.int("open_tasks"),
            overdueTasks = json.int("overdue_tasks"),
        )
    }
}

data class Role(
    val code: String,
    val label: String,
    val description: String,
    val usersCount: Int,
    val permissions: List<String>,
) {
    companion object {
        fun fromJson(json: JSONObject): Role {
            val list = json.optJSONArray("permissions")
            return Role(
                code = json.str("code"),
                label = json.str("label"),
                description = json.str("description"),
                usersCount = json.int("users_count"),
                permissions = if (list == null) emptyList() else (0 until list.length()).map { list.getString(it) },
            )
        }
    }
}
