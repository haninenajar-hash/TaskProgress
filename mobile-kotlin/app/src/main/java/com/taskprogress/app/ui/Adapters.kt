package com.taskprogress.app.ui

import android.content.Context
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.TextView
import com.taskprogress.app.R
import com.taskprogress.app.data.AppNotification
import com.taskprogress.app.data.Deliverable
import com.taskprogress.app.data.Project
import com.taskprogress.app.data.Task
import com.taskprogress.app.data.User

// Adaptateurs des ListView (même principe que ProduitAdapter au TP2) :
// getView() réutilise la ligne existante ou l'inflate, puis la remplit.

class TaskAdapter(context: Context, tasks: List<Task>, private val showAssignee: Boolean) :
    ArrayAdapter<Task>(context, 0, tasks) {
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = convertView ?: inflate(parent, R.layout.row_task).apply { setBackgroundResource(R.drawable.bg_card_ripple) }
        bindTask(view, getItem(position)!!, showProject = true, showAssignee = showAssignee)
        return view
    }
}

class ProjectAdapter(context: Context, projects: List<Project>) : ArrayAdapter<Project>(context, 0, projects) {
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = convertView ?: inflate(parent, R.layout.row_project).apply { setBackgroundResource(R.drawable.bg_card_ripple) }
        bindProject(view, getItem(position)!!)
        return view
    }
}

class UserAdapter(context: Context, users: List<User>) : ArrayAdapter<User>(context, 0, users) {
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = convertView ?: inflate(parent, R.layout.row_item).apply { setBackgroundResource(R.drawable.bg_card_ripple) }
        val user = getItem(position)!!
        val workload = if (user.isActive && !user.isManager) {
            "${user.openTasks} ouverte(s)" + if (user.overdueTasks > 0) " · ${user.overdueTasks} retard" else ""
        } else ""
        bindItem(view, user.fullName, "${user.jobTitle}  ·  ${user.department}", workload, initials = user.initials)
        view.findViewById<TextView>(R.id.item_trailing).apply {
            text = listOf(if (user.isActive) user.roleLabel else "Désactivé", workload).filter { it.isNotEmpty() }.joinToString("\n")
            setTextColor(context.color(if (user.overdueTasks > 0) R.color.danger else R.color.ink_secondary))
        }
        view.findViewById<TextView>(R.id.item_avatar).alpha = if (user.isActive) 1f else 0.45f
        return view
    }
}

class NotificationAdapter(context: Context, items: List<AppNotification>) :
    ArrayAdapter<AppNotification>(context, 0, items) {
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = convertView ?: inflate(parent, R.layout.row_item).apply { setBackgroundResource(R.drawable.bg_card_ripple) }
        val n = getItem(position)!!
        bindItem(view, n.title, n.message, timeAgo(n.createdAt), icon = notificationIcon(n.type))
        view.setBackgroundResource(if (n.isRead) R.drawable.bg_card_ripple else R.drawable.bg_card_unread)
        view.findViewById<TextView>(R.id.item_title).alpha = if (n.isRead) 0.8f else 1f
        view.findViewById<TextView>(R.id.item_trailing).setTextColor(context.color(R.color.ink_tertiary))
        return view
    }
}

class DeliverableAdapter(context: Context, items: List<Deliverable>) : ArrayAdapter<Deliverable>(context, 0, items) {
    override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
        val view = convertView ?: inflate(parent, R.layout.row_item).apply { setBackgroundResource(R.drawable.bg_card_ripple) }
        val d = getItem(position)!!
        bindItem(view, d.originalName, "${d.taskTitle}\n${d.uploadedByName}  ·  v${d.version}  ·  ${timeAgo(d.submittedAt)}",
            icon = fileIcon(d.extension))
        view.findViewById<TextView>(R.id.item_trailing).asTag(deliverableStatusLabel(d.status), deliverableStatusColor(d.status))
        return view
    }
}
