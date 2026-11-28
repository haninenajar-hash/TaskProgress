<?php
// Tâches, mise à jour de l'avancement et commentaires.
// Un employé ne voit et ne modifie que les tâches qui lui sont attribuées.

const TASK_COLUMNS = "t.id, t.project_id, t.assignee_id, t.created_by, t.title, t.description, t.priority, t.status,
                      t.progress, t.expected_deliverables, t.created_at, t.start_date, t.due_date, t.completed_at,
                      t.updated_at, p.name AS project_name, p.status AS project_status, p.manager_id,
                      CONCAT(a.first_name, ' ', a.last_name) AS assignee_name,
                      CONCAT(c.first_name, ' ', c.last_name) AS created_by_name,
                      (t.due_date < CURDATE() AND t.status <> 'done') AS is_overdue,
                      (SELECT COUNT(*) FROM deliverables d WHERE d.task_id = t.id) AS deliverables_count";

const TASK_FROM = ' FROM tasks t
                    JOIN projects p ON p.id = t.project_id
                    LEFT JOIN users a ON a.id = t.assignee_id
                    LEFT JOIN users c ON c.id = t.created_by ';

function tasks_list(): void
{
    $user = current_user();
    $sql = 'SELECT ' . TASK_COLUMNS . TASK_FROM;
    $params = [];
    if (is_manager($user)) {
        $sql .= 'WHERE p.manager_id = ?';
    } else {
        $sql .= 'WHERE t.assignee_id = ?';
    }
    $params[] = $user['id'];

    if ($projectId = query_int('project_id')) {
        $sql .= ' AND t.project_id = ?';
        $params[] = $projectId;
    } else {
        $sql .= " AND p.status <> 'archived'";
    }
    if (($status = query_string('status')) && in_array($status, TASK_STATUSES, true)) {
        $sql .= ' AND t.status = ?';
        $params[] = $status;
    }
    if ($status === 'open') {
        $sql .= " AND t.status <> 'done'";
    }
    if ($assignee = query_int('assignee_id')) {
        $sql .= ' AND t.assignee_id = ?';
        $params[] = $assignee;
    }
    if (query_string('overdue') === '1') {
        $sql .= " AND t.due_date < CURDATE() AND t.status <> 'done'";
    }
    if ($q = query_string('q')) {
        $sql .= ' AND t.title LIKE ?';
        $params[] = '%' . $q . '%';
    }
    $sql .= " ORDER BY (t.status = 'done'), t.due_date, FIELD(t.priority, 'critical', 'high', 'medium', 'low')";
    json_response(['tasks' => fetch_all($sql, $params)]);
}

function tasks_show(int $id): void
{
    $user = current_user();
    $task = find_task_for_user($id, $user);
    $task['comments'] = fetch_all("SELECT c.id, c.body, c.created_at, c.author_id,
                                          CONCAT(u.first_name, ' ', u.last_name) AS author_name, r.code AS author_role
                                   FROM task_comments c JOIN users u ON u.id = c.author_id JOIN roles r ON r.id = u.role_id
                                   WHERE c.task_id = ? ORDER BY c.created_at", [$id]);
    $task['deliverables'] = task_deliverables($id);
    $task['history'] = fetch_all(activity_select_sql() . ' WHERE h.task_id = ? ORDER BY h.id DESC', [$id]);
    json_response(['task' => $task]);
}

function tasks_create(): void
{
    $manager = current_user();
    require_manager($manager);
    $v = new Validator(request_body());
    $projectId = $v->int('project_id', 'Le projet', 1, PHP_INT_MAX);
    $data = validate_task($v, true);
    $v->check();

    $project = find_editable_project($projectId, $manager);
    check_assignee($projectId, $data['assignee_id']);
    check_task_dates($data['start_date'], $data['due_date']);

    query('INSERT INTO tasks (project_id, assignee_id, created_by, title, description, priority, expected_deliverables, start_date, due_date)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [$projectId, $data['assignee_id'], $manager['id'], $data['title'], $data['description'] ?? '',
         $data['priority'] ?? 'medium', $data['expected_deliverables'] ?? '', $data['start_date'], $data['due_date']]);
    $id = last_id();
    log_activity($manager['id'], 'task_created', "Tâche « {$data['title']} » créée", $projectId, $id);
    notify($data['assignee_id'], 'task_assigned', 'Nouvelle tâche',
        "« {$data['title']} » vous a été attribuée dans le projet « {$project['name']} ».", $id, $projectId);
    json_response(['task' => find_task_for_user($id, $manager)], 201);
}

/** Modification complète par le manager (contenu, responsable, dates, statut). */
function tasks_update(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $task = find_task_for_user($id, $manager);
    ensure_project_writable($task);
    $v = new Validator(request_body());
    $data = validate_task($v, false);
    $status = $v->choice('status', 'Le statut', TASK_STATUSES, false);
    $progress = $v->int('progress', "L'avancement", 0, 100, false);
    $v->check();

    $start = $data['start_date'] ?? $task['start_date'];
    $due = $data['due_date'] ?? $task['due_date'];
    check_task_dates($start, $due);
    if ($data['assignee_id'] !== null) {
        check_assignee((int) $task['project_id'], $data['assignee_id']);
    }

    $changes = $data;
    if ($status !== null) {
        $changes['status'] = $status;
        // Le manager qui passe la tâche à « Terminée » la valide : avancement à 100 %.
        if ($status === 'done') {
            $progress = 100;
        }
    }
    if ($progress !== null) {
        $changes['progress'] = $progress;
    }
    $fields = [];
    $params = [];
    foreach ($changes as $column => $value) {
        if ($value !== null) {
            $fields[] = "$column = ?";
            $params[] = $value;
        }
    }
    if ($status !== null) {
        $fields[] = $status === 'done' ? 'completed_at = NOW()' : 'completed_at = NULL';
    }
    if (!$fields) {
        json_response(['task' => $task]);
    }
    $params[] = $id;
    query('UPDATE tasks SET ' . implode(', ', $fields) . ' WHERE id = ?', $params);

    $title = $data['title'] ?? $task['title'];
    $projectId = (int) $task['project_id'];
    $newAssignee = $data['assignee_id'];
    if ($newAssignee !== null && $newAssignee !== (int) $task['assignee_id']) {
        log_activity($manager['id'], 'assignee_changed', "Responsable de « $title » modifié", $projectId, $id,
            $task['assignee_name'], fetch_value("SELECT CONCAT(first_name, ' ', last_name) FROM users WHERE id = ?", [$newAssignee]));
        notify($newAssignee, 'task_assigned', 'Nouvelle tâche', "« $title » vous a été attribuée.", $id, $projectId);
    }
    if ($status !== null && $status !== $task['status']) {
        log_activity($manager['id'], 'status_changed', "Statut de « $title » modifié", $projectId, $id, $task['status'], $status);
    }
    if ($progress !== null && $progress !== (int) $task['progress']) {
        log_activity($manager['id'], 'progress_changed', "Avancement de « $title » modifié", $projectId, $id, (string) $task['progress'], (string) $progress);
    }
    log_activity($manager['id'], 'task_updated', "Tâche « $title » modifiée", $projectId, $id);
    $assignee = $newAssignee ?? ($task['assignee_id'] !== null ? (int) $task['assignee_id'] : null);
    notify($assignee, 'task_updated', 'Tâche modifiée', "Le manager a modifié la tâche « $title ».", $id, $projectId);
    json_response(['task' => find_task_for_user($id, $manager)]);
}

/** Mise à jour du statut et de l'avancement (employé responsable ou manager). */
function tasks_progress(int $id): void
{
    $user = current_user();
    $task = find_task_for_user($id, $user);
    ensure_project_writable($task);
    $v = new Validator(request_body());
    $allowed = is_manager($user) ? TASK_STATUSES : ['todo', 'in_progress'];
    $status = $v->choice('status', 'Le statut', $allowed, false);
    $progress = $v->int('progress', "L'avancement", 0, 100, false);
    $comment = $v->string('comment', 'Le commentaire', 2000, false);
    $v->check();

    if (!is_manager($user)) {
        if ($task['status'] === 'done') {
            fail('Cette tâche a été validée par le manager : elle ne peut plus être modifiée.', 409);
        }
        if ($task['status'] === 'pending_review' && $status !== null) {
            fail('Un livrable est en attente de validation : le statut sera mis à jour par le manager.', 409);
        }
    }
    if ($status === null && $progress === null && ($comment === null || $comment === '')) {
        fail('Aucune modification à enregistrer.', 422);
    }

    $projectId = (int) $task['project_id'];
    $title = $task['title'];
    if ($status !== null && $status !== $task['status']) {
        query('UPDATE tasks SET status = ?, completed_at = ' . ($status === 'done' ? 'NOW()' : 'NULL') . ' WHERE id = ?', [$status, $id]);
        log_activity($user['id'], 'status_changed', "Statut de « $title » : " . status_label($status), $projectId, $id, $task['status'], $status);
    }
    if ($status === 'done') {
        $progress = 100;
    }
    if ($progress !== null && $progress !== (int) $task['progress']) {
        query('UPDATE tasks SET progress = ? WHERE id = ?', [$progress, $id]);
        log_activity($user['id'], 'progress_changed', "Avancement de « $title » : $progress %", $projectId, $id, (string) $task['progress'], (string) $progress);
    }
    if ($comment !== null && $comment !== '') {
        add_comment($task, $user, $comment);
    }
    if (!is_manager($user)) {
        $summary = $progress !== null ? " ($progress %)" : '';
        notify((int) $task['manager_id'], 'task_updated', 'Mise à jour d\'une tâche',
            full_name($user) . " a mis à jour « $title »$summary.", $id, $projectId);
    } else {
        notify($task['assignee_id'] !== null ? (int) $task['assignee_id'] : null, 'task_updated', 'Tâche modifiée',
            "Le manager a mis à jour « $title ».", $id, $projectId);
    }
    json_response(['task' => find_task_for_user($id, $user)]);
}

function tasks_delete(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $task = find_task_for_user($id, $manager);
    ensure_project_writable($task);
    foreach (fetch_all('SELECT stored_name FROM deliverables WHERE task_id = ?', [$id]) as $file) {
        $path = config('upload_dir') . '/' . $file['stored_name'];
        if (is_file($path)) {
            unlink($path);
        }
    }
    query('DELETE FROM tasks WHERE id = ?', [$id]);
    log_activity($manager['id'], 'task_deleted', "Tâche « {$task['title']} » supprimée", (int) $task['project_id']);
    json_response(['message' => 'Tâche supprimée.']);
}

function tasks_add_comment(int $id): void
{
    $user = current_user();
    $task = find_task_for_user($id, $user);
    $v = new Validator(request_body());
    $body = $v->string('body', 'Le commentaire', 2000);
    $v->check();
    add_comment($task, $user, $body);
    json_response(['comments' => fetch_all("SELECT c.id, c.body, c.created_at, c.author_id,
                                                   CONCAT(u.first_name, ' ', u.last_name) AS author_name, r.code AS author_role
                                            FROM task_comments c JOIN users u ON u.id = c.author_id JOIN roles r ON r.id = u.role_id
                                            WHERE c.task_id = ? ORDER BY c.created_at", [$id])], 201);
}

// ----------------------------------------------------------------- outils

function validate_task(Validator $v, bool $creating): array
{
    return [
        'title' => $v->string('title', 'Le titre', 200, $creating, 3),
        'description' => $v->string('description', 'La description', 5000, false),
        'assignee_id' => $v->int('assignee_id', "L'employé responsable", 1, PHP_INT_MAX, $creating),
        'priority' => $v->choice('priority', 'La priorité', TASK_PRIORITIES, false),
        'start_date' => $v->date('start_date', 'La date de début', $creating),
        'due_date' => $v->date('due_date', "L'échéance", $creating),
        'expected_deliverables' => $v->string('expected_deliverables', 'Les livrables attendus', 2000, false),
    ];
}

function check_task_dates(string $start, string $due): void
{
    if ($due < $start) {
        fail("L'échéance doit être postérieure ou égale à la date de début.", 422, ['due_date' => 'Échéance invalide.']);
    }
}

/** Le responsable doit être un employé actif et membre du projet. */
function check_assignee(int $projectId, int $userId): void
{
    $ok = fetch_value("SELECT COUNT(*) FROM project_members pm
                       JOIN users u ON u.id = pm.user_id JOIN roles r ON r.id = u.role_id
                       WHERE pm.project_id = ? AND pm.user_id = ? AND u.status = 'active' AND r.code = 'employee'",
        [$projectId, $userId]);
    if ((int) $ok === 0) {
        fail("L'employé choisi doit être un membre actif du projet.", 422, ['assignee_id' => 'Employé non membre du projet.']);
    }
}

/** Tâche visible par l'utilisateur : manager du projet ou employé responsable. */
function find_task_for_user(int $id, array $user): array
{
    $task = fetch_one('SELECT ' . TASK_COLUMNS . TASK_FROM . ' WHERE t.id = ?', [$id]);
    if ($task === null) {
        fail('Tâche introuvable.', 404);
    }
    $allowed = is_manager($user)
        ? (int) $task['manager_id'] === (int) $user['id']
        : (int) $task['assignee_id'] === (int) $user['id'];
    if (!$allowed) {
        fail("Vous n'avez pas accès à cette tâche.", 403);
    }
    return $task;
}

function ensure_project_writable(array $task): void
{
    if ($task['project_status'] === 'archived') {
        fail('Le projet de cette tâche est archivé : elle est en lecture seule.', 409);
    }
}

function add_comment(array $task, array $user, string $body): void
{
    query('INSERT INTO task_comments (task_id, author_id, body) VALUES (?, ?, ?)', [$task['id'], $user['id'], $body]);
    $projectId = (int) $task['project_id'];
    log_activity($user['id'], 'comment_added', "Commentaire sur « {$task['title']} »", $projectId, (int) $task['id']);
    if (is_manager($user)) {
        $target = $task['assignee_id'] !== null ? (int) $task['assignee_id'] : null;
        notify($target, 'comment_added', 'Commentaire du manager', "Nouveau commentaire sur « {$task['title']} ».", (int) $task['id'], $projectId);
    } else {
        notify((int) $task['manager_id'], 'comment_added', 'Nouveau commentaire',
            full_name($user) . " a commenté « {$task['title']} ».", (int) $task['id'], $projectId);
    }
}

function task_deliverables(int $taskId): array
{
    $deliverables = fetch_all("SELECT d.id, d.task_id, d.original_name, d.mime_type, d.size_bytes, d.version, d.status,
                                      d.note, d.submitted_at, CONCAT(u.first_name, ' ', u.last_name) AS uploaded_by_name
                               FROM deliverables d JOIN users u ON u.id = d.uploaded_by
                               WHERE d.task_id = ? ORDER BY d.version DESC", [$taskId]);
    foreach ($deliverables as &$d) {
        $d['reviews'] = fetch_all("SELECT r.id, r.decision, r.comment, r.reviewed_at,
                                          CONCAT(u.first_name, ' ', u.last_name) AS reviewer_name
                                   FROM deliverable_reviews r JOIN users u ON u.id = r.reviewer_id
                                   WHERE r.deliverable_id = ? ORDER BY r.reviewed_at DESC", [$d['id']]);
    }
    return $deliverables;
}
