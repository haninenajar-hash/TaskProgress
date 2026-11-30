package com.taskprogress.app.data

import org.json.JSONObject
import java.time.LocalDate

data class Project(
    val id: Int,
    val name: String,
    val description: String,
    val startDate: LocalDate?,
    val endDate: LocalDate?,
    val status: String,
    val managerName: String,
    val membersCount: Int,
    val tasksCount: Int,
    val doneCount: Int,
    val overdueCount: Int,
    val progress: Int,
    val members: List<Member>,
    val tasks: List<Task>,
    val activity: List<HistoryEntry>,
) {
    val isArchived get() = status == "archived"

    companion object {
        fun fromJson(json: JSONObject) = Project(
            id = json.int("id"),
            name = json.str("name"),
            description = json.str("description"),
            startDate = json.date("start_date"),
            endDate = json.date("end_date"),
            status = json.str("status"),
            managerName = json.str("manager_name"),
            membersCount = json.int("members_count"),
            tasksCount = json.int("tasks_count"),
            doneCount = json.int("done_count"),
            overdueCount = json.int("overdue_count"),
            progress = json.int("progress"),
            members = json.optJSONArray("members").mapObjects(Member::fromJson),
            tasks = json.optJSONArray("tasks").mapObjects(Task::fromJson),
            activity = json.optJSONArray("activity").mapObjects(HistoryEntry::fromJson),
        )
    }
}

/** Employé membre d'un projet. */
data class Member(
    val id: Int,
    val firstName: String,
    val lastName: String,
    val jobTitle: String,
    val status: String,
    val openTasks: Int,
) {
    val fullName get() = "$firstName $lastName"
    val initials get() = "${firstName.take(1)}${lastName.take(1)}".uppercase()

    companion object {
        fun fromJson(json: JSONObject) = Member(
            id = json.int("id"),
            firstName = json.str("first_name"),
            lastName = json.str("last_name"),
            jobTitle = json.str("job_title"),
            status = json.str("status"),
            openTasks = json.int("open_tasks"),
        )
    }
}
