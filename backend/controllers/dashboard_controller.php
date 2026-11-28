<?php
// Tableaux de bord (indicateurs calculés en SQL à partir des données réelles) et historique.

function dashboard(): void
{
    $user = current_user();
    check_deadline_notifications($user);
    if (is_manager($user)) {
        json_response(['dashboard' => manager_dashboard((int) $user['id'])]);
    }
    json_response(['dashboard' => employee_dashboard((int) $user['id'])]);
}

function employee_dashboard(int $userId): array
{
    $counts = fetch_one("SELECT COUNT(*) AS assigned,
                                CAST(COALESCE(SUM(t.status = 'done'), 0) AS SIGNED) AS done,
                                CAST(COALESCE(SUM(t.status IN ('in_progress', 'to_fix')), 0) AS SIGNED) AS in_progress,
                                CAST(COALESCE(SUM(t.status = 'todo'), 0) AS SIGNED) AS todo,
                                CAST(COALESCE(SUM(t.status = 'pending_review'), 0) AS SIGNED) AS pending_review,
                                CAST(COALESCE(SUM(t.due_date < CURDATE() AND t.status <> 'done'), 0) AS SIGNED) AS overdue,
                                CAST(ROUND(COALESCE(AVG(t.progress), 0)) AS SIGNED) AS progress_rate
                         FROM tasks t JOIN projects p ON p.id = t.project_id
                         WHERE t.assignee_id = ? AND p.status <> 'archived'", [$userId]);
    $upcoming = fetch_all("SELECT t.id, t.title, t.status, t.priority, t.progress, t.due_date, p.name AS project_name,
                                  (t.due_date < CURDATE()) AS is_overdue
                           FROM tasks t JOIN projects p ON p.id = t.project_id
                           WHERE t.assignee_id = ? AND t.status <> 'done' AND p.status <> 'archived'
                           ORDER BY t.due_date LIMIT 5", [$userId]);
    $pending = fetch_all("SELECT d.id, d.original_name, d.submitted_at, d.version, t.id AS task_id, t.title AS task_title
                          FROM deliverables d JOIN tasks t ON t.id = d.task_id
                          WHERE d.uploaded_by = ? AND d.status = 'submitted' ORDER BY d.submitted_at DESC", [$userId]);
    $activity = fetch_all(activity_select_sql() . ' WHERE h.actor_id = ? OR t.assignee_id = ?
                          ORDER BY h.created_at DESC, h.id DESC LIMIT 8', [$userId, $userId]);
    return [
        'role' => 'employee',
        'counts' => $counts,
        'upcoming' => $upcoming,
        'pending_deliverables' => $pending,
        'activity' => $activity,
    ];
}

function manager_dashboard(int $managerId): array
{
    $counts = fetch_one("SELECT COUNT(t.id) AS total_tasks,
                                CAST(COALESCE(SUM(t.status = 'done'), 0) AS SIGNED) AS done,
                                CAST(COALESCE(SUM(t.status IN ('in_progress', 'to_fix')), 0) AS SIGNED) AS in_progress,
                                CAST(COALESCE(SUM(t.due_date < CURDATE() AND t.status <> 'done'), 0) AS SIGNED) AS overdue,
                                CAST(ROUND(COALESCE(AVG(t.progress), 0)) AS SIGNED) AS global_progress
                         FROM tasks t JOIN projects p ON p.id = t.project_id
                         WHERE p.manager_id = ? AND p.status <> 'archived'", [$managerId]);
    $counts['active_projects'] = (int) fetch_value("SELECT COUNT(*) FROM projects WHERE manager_id = ? AND status = 'active'", [$managerId]);
    $counts['pending_deliverables'] = (int) fetch_value("SELECT COUNT(*) FROM deliverables d
                                                         JOIN tasks t ON t.id = d.task_id JOIN projects p ON p.id = t.project_id
                                                         WHERE p.manager_id = ? AND d.status = 'submitted'", [$managerId]);

    // Répartition par statut : toujours les 5 statuts, même à zéro.
    $byStatus = array_fill_keys(TASK_STATUSES, 0);
    foreach (fetch_all("SELECT t.status, COUNT(*) AS total FROM tasks t JOIN projects p ON p.id = t.project_id
                        WHERE p.manager_id = ? AND p.status <> 'archived' GROUP BY t.status", [$managerId]) as $row) {
        $byStatus[$row['status']] = (int) $row['total'];
    }
    $projects = fetch_all("SELECT p.id, p.name, p.status, p.end_date, COUNT(t.id) AS tasks,
                                  CAST(COALESCE(SUM(t.status = 'done'), 0) AS SIGNED) AS done,
                                  CAST(ROUND(COALESCE(AVG(t.progress), 0)) AS SIGNED) AS progress,
                                  CAST(COALESCE(SUM(t.due_date < CURDATE() AND t.status <> 'done'), 0) AS SIGNED) AS overdue
                           FROM projects p LEFT JOIN tasks t ON t.project_id = p.id
                           WHERE p.manager_id = ? AND p.status <> 'archived'
                           GROUP BY p.id, p.name, p.status, p.end_date ORDER BY p.end_date", [$managerId]);
    $workload = fetch_all("SELECT u.id, CONCAT(u.first_name, ' ', u.last_name) AS name, u.job_title,
                                  CAST(COALESCE(SUM(t.status <> 'done'), 0) AS SIGNED) AS open_tasks,
                                  CAST(COALESCE(SUM(t.due_date < CURDATE() AND t.status <> 'done'), 0) AS SIGNED) AS overdue,
                                  CAST(COALESCE(SUM(t.status = 'done'), 0) AS SIGNED) AS done,
                                  CAST(ROUND(COALESCE(AVG(t.progress), 0)) AS SIGNED) AS progress
                           FROM users u
                           JOIN tasks t ON t.assignee_id = u.id
                           JOIN projects p ON p.id = t.project_id
                           WHERE p.manager_id = ? AND p.status <> 'archived'
                           GROUP BY u.id, u.first_name, u.last_name, u.job_title
                           ORDER BY open_tasks DESC, u.last_name", [$managerId]);
    $overdueTasks = fetch_all("SELECT t.id, t.title, t.due_date, t.progress, t.status, p.name AS project_name,
                                      CONCAT(a.first_name, ' ', a.last_name) AS assignee_name,
                                      DATEDIFF(CURDATE(), t.due_date) AS days_late
                               FROM tasks t JOIN projects p ON p.id = t.project_id LEFT JOIN users a ON a.id = t.assignee_id
                               WHERE p.manager_id = ? AND p.status <> 'archived' AND t.status <> 'done' AND t.due_date < CURDATE()
                               ORDER BY t.due_date", [$managerId]);
    return [
        'role' => 'manager',
        'counts' => $counts,
        'by_status' => $byStatus,
        'projects' => $projects,
        'workload' => $workload,
        'overdue_tasks' => $overdueTasks,
    ];
}

/** Historique : le sien pour un employé, celui de ses projets pour un manager. */
function activity_list(): void
{
    $user = current_user();
    $limit = min(max(query_int('limit') ?? 50, 1), 200);
    if (is_manager($user)) {
        $rows = fetch_all(activity_select_sql() . ' WHERE h.actor_id = ? OR p.manager_id = ?
                          ORDER BY h.created_at DESC, h.id DESC LIMIT ' . $limit, [$user['id'], $user['id']]);
    } else {
        $rows = fetch_all(activity_select_sql() . ' WHERE h.actor_id = ? OR t.assignee_id = ?
                          ORDER BY h.created_at DESC, h.id DESC LIMIT ' . $limit, [$user['id'], $user['id']]);
    }
    json_response(['activity' => $rows]);
}
