<?php
// Historique d'activité, notifications et libellés métier.

const TASK_STATUSES = ['todo', 'in_progress', 'pending_review', 'to_fix', 'done'];
const TASK_PRIORITIES = ['low', 'medium', 'high', 'critical'];
const PROJECT_STATUSES = ['planned', 'active', 'on_hold', 'completed', 'archived'];

function status_label(string $status): string
{
    $labels = [
        'todo' => 'À faire',
        'in_progress' => 'En cours',
        'pending_review' => 'En attente de validation',
        'to_fix' => 'À corriger',
        'done' => 'Terminée',
    ];
    return $labels[$status] ?? $status;
}

function log_activity(?int $actorId, string $action, string $details, ?int $projectId = null,
                      ?int $taskId = null, ?string $old = null, ?string $new = null): void
{
    query('INSERT INTO activity_history (actor_id, project_id, task_id, action, old_value, new_value, details)
           VALUES (?, ?, ?, ?, ?, ?, ?)',
        [$actorId, $projectId, $taskId, $action, $old, $new, mb_substr($details, 0, 500)]);
}

/** Début de requête commun pour lire l'historique (auteur, projet et tâche). */
function activity_select_sql(): string
{
    return "SELECT h.id, h.action, h.old_value, h.new_value, h.details, h.created_at, h.project_id, h.task_id,
                   CONCAT(u.first_name, ' ', u.last_name) AS actor_name, p.name AS project_name, t.title AS task_title
            FROM activity_history h
            LEFT JOIN users u ON u.id = h.actor_id
            LEFT JOIN projects p ON p.id = h.project_id
            LEFT JOIN tasks t ON t.id = h.task_id";
}

function notify(?int $userId, string $type, string $title, string $message, ?int $taskId = null, ?int $projectId = null): void
{
    if ($userId === null) {
        return;
    }
    query('INSERT INTO notifications (user_id, type, title, message, task_id, project_id) VALUES (?, ?, ?, ?, ?, ?)',
        [$userId, $type, $title, mb_substr($message, 0, 500), $taskId, $projectId]);
}

/**
 * Crée (une seule fois par tâche) les alertes « échéance proche » (≤ 2 jours)
 * et « échéance dépassée ». Appelée à la consultation des notifications et du tableau de bord.
 */
function check_deadline_notifications(array $user): void
{
    if (is_manager($user)) {
        // Le manager est alerté des tâches en retard de ses projets.
        $tasks = fetch_all("SELECT t.id, t.title, t.project_id, t.due_date
                            FROM tasks t JOIN projects p ON p.id = t.project_id
                            WHERE p.manager_id = ? AND p.status <> 'archived'
                              AND t.status <> 'done' AND t.due_date < CURDATE()", [$user['id']]);
        foreach ($tasks as $t) {
            create_deadline_notification($user['id'], 'deadline_overdue', $t);
        }
        return;
    }
    $tasks = fetch_all("SELECT t.id, t.title, t.project_id, t.due_date, (t.due_date < CURDATE()) AS overdue
                        FROM tasks t JOIN projects p ON p.id = t.project_id
                        WHERE t.assignee_id = ? AND p.status <> 'archived' AND t.status <> 'done'
                          AND t.due_date <= DATE_ADD(CURDATE(), INTERVAL 2 DAY)", [$user['id']]);
    foreach ($tasks as $t) {
        create_deadline_notification($user['id'], $t['overdue'] ? 'deadline_overdue' : 'deadline_soon', $t);
    }
}

function create_deadline_notification(int $userId, string $type, array $task): void
{
    $exists = fetch_value('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND task_id = ? AND type = ?',
        [$userId, $task['id'], $type]);
    if ((int) $exists > 0) {
        return;
    }
    $date = date('d/m/Y', strtotime($task['due_date']));
    if ($type === 'deadline_overdue') {
        notify($userId, $type, 'Échéance dépassée', "« {$task['title']} » devait être terminée le $date.", $task['id'], $task['project_id']);
    } else {
        notify($userId, $type, 'Échéance proche', "« {$task['title']} » est à rendre le $date.", $task['id'], $task['project_id']);
    }
}
