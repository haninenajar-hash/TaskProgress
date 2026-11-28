<?php
// Projets et membres. Un manager voit les projets qu'il dirige ;
// un employé voit uniquement les projets dont il est membre.

const PROJECT_COLUMNS = "p.id, p.name, p.description, p.start_date, p.end_date, p.status, p.manager_id,
                         p.created_at, p.updated_at,
                         CONCAT(m.first_name, ' ', m.last_name) AS manager_name,
                         (SELECT COUNT(*) FROM project_members pm2 WHERE pm2.project_id = p.id) AS members_count,
                         (SELECT COUNT(*) FROM tasks t WHERE t.project_id = p.id) AS tasks_count,
                         (SELECT COUNT(*) FROM tasks t WHERE t.project_id = p.id AND t.status = 'done') AS done_count,
                         (SELECT COUNT(*) FROM tasks t WHERE t.project_id = p.id AND t.status <> 'done'
                                                       AND t.due_date < CURDATE()) AS overdue_count,
                         (SELECT CAST(ROUND(COALESCE(AVG(t.progress), 0)) AS SIGNED) FROM tasks t WHERE t.project_id = p.id) AS progress";

function projects_list(): void
{
    $user = current_user();
    $sql = 'SELECT ' . PROJECT_COLUMNS . ' FROM projects p JOIN users m ON m.id = p.manager_id ';
    $params = [];
    if (is_manager($user)) {
        $sql .= 'WHERE p.manager_id = ?';
    } else {
        $sql .= 'JOIN project_members me ON me.project_id = p.id WHERE me.user_id = ?';
    }
    $params[] = $user['id'];

    $status = query_string('status') ?? 'current';
    if ($status === 'archived') {
        $sql .= " AND p.status = 'archived'";
    } elseif ($status !== 'all') {
        $sql .= " AND p.status <> 'archived'";
    }
    $sql .= " ORDER BY FIELD(p.status, 'active', 'planned', 'on_hold', 'completed', 'archived'), p.end_date";
    json_response(['projects' => fetch_all($sql, $params)]);
}

function projects_show(int $id): void
{
    $user = current_user();
    $project = find_project_for_user($id, $user);
    $project['members'] = project_members($id);
    $taskSql = "SELECT t.id, t.title, t.priority, t.status, t.progress, t.start_date, t.due_date, t.assignee_id,
                       CONCAT(a.first_name, ' ', a.last_name) AS assignee_name,
                       (t.due_date < CURDATE() AND t.status <> 'done') AS is_overdue
                FROM tasks t LEFT JOIN users a ON a.id = t.assignee_id
                WHERE t.project_id = ?";
    $params = [$id];
    if (!is_manager($user)) {
        $taskSql .= ' AND t.assignee_id = ?';
        $params[] = $user['id'];
    }
    $project['tasks'] = fetch_all($taskSql . ' ORDER BY t.due_date', $params);
    $project['activity'] = fetch_all(activity_select_sql() . ' WHERE h.project_id = ? ORDER BY h.id DESC LIMIT 15', [$id]);
    json_response(['project' => $project]);
}

function projects_create(): void
{
    $manager = current_user();
    require_manager($manager);
    $v = new Validator(request_body());
    $data = validate_project($v, true);
    $memberIds = $v->idList('member_ids', 'Les membres');
    $v->check();
    $members = check_employees($memberIds);

    db()->beginTransaction();
    query('INSERT INTO projects (name, description, start_date, end_date, manager_id, status) VALUES (?, ?, ?, ?, ?, ?)',
        [$data['name'], $data['description'], $data['start_date'], $data['end_date'], $manager['id'], $data['status'] ?? 'active']);
    $id = last_id();
    log_activity($manager['id'], 'project_created', "Projet « {$data['name']} » créé", $id);
    foreach ($members as $member) {
        add_member($id, $member, $manager, $data['name']);
    }
    db()->commit();
    json_response(['project' => find_project_for_user($id, $manager)], 201);
}

function projects_update(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $project = find_editable_project($id, $manager);
    $v = new Validator(request_body());
    $data = validate_project($v, false);
    $v->check();

    $start = $data['start_date'] ?? $project['start_date'];
    $end = $data['end_date'] ?? $project['end_date'];
    if ($end < $start) {
        fail('La date de fin doit être postérieure ou égale à la date de début.', 422, ['end_date' => 'Date de fin invalide.']);
    }
    $fields = [];
    $params = [];
    foreach ($data as $column => $value) {
        if ($value !== null) {
            $fields[] = "$column = ?";
            $params[] = $value;
        }
    }
    if ($fields) {
        $params[] = $id;
        query('UPDATE projects SET ' . implode(', ', $fields) . ' WHERE id = ?', $params);
        $details = "Projet « " . ($data['name'] ?? $project['name']) . " » modifié";
        if (($data['status'] ?? null) !== null && $data['status'] !== $project['status']) {
            log_activity($manager['id'], 'project_status_changed', $details, $id, null, $project['status'], $data['status']);
        } else {
            log_activity($manager['id'], 'project_updated', $details, $id);
        }
    }
    json_response(['project' => find_project_for_user($id, $manager)]);
}

function projects_archive(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $project = find_editable_project($id, $manager);
    query("UPDATE projects SET status = 'archived' WHERE id = ?", [$id]);
    log_activity($manager['id'], 'project_archived', "Projet « {$project['name']} » archivé", $id, null, $project['status'], 'archived');
    json_response(['project' => find_project_for_user($id, $manager)]);
}

function projects_delete(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $project = find_project_for_user($id, $manager);
    if ((int) $project['tasks_count'] > 0) {
        fail('Ce projet contient des tâches : archivez-le plutôt que de le supprimer.', 409);
    }
    query('DELETE FROM projects WHERE id = ?', [$id]);
    log_activity($manager['id'], 'project_deleted', "Projet « {$project['name']} » supprimé");
    json_response(['message' => 'Projet supprimé.']);
}

function projects_add_member(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $project = find_editable_project($id, $manager);
    $v = new Validator(request_body());
    $userId = $v->int('user_id', "L'employé", 1, PHP_INT_MAX);
    $v->check();
    $employee = check_employees([$userId])[0];
    if (fetch_value('SELECT COUNT(*) FROM project_members WHERE project_id = ? AND user_id = ?', [$id, $userId]) > 0) {
        fail('Cet employé fait déjà partie du projet.', 409);
    }
    add_member($id, $employee, $manager, $project['name']);
    json_response(['members' => project_members($id)], 201);
}

function projects_remove_member(int $id, int $userId): void
{
    $manager = current_user();
    require_manager($manager);
    $project = find_editable_project($id, $manager);
    $open = fetch_value("SELECT COUNT(*) FROM tasks WHERE project_id = ? AND assignee_id = ? AND status <> 'done'", [$id, $userId]);
    if ($open > 0) {
        fail('Cet employé a encore des tâches ouvertes dans ce projet : réaffectez-les avant de le retirer.', 409);
    }
    $member = fetch_one('SELECT first_name, last_name FROM users WHERE id = ?', [$userId]);
    query('DELETE FROM project_members WHERE project_id = ? AND user_id = ?', [$id, $userId]);
    if ($member) {
        log_activity($manager['id'], 'member_removed', full_name($member) . " retiré du projet « {$project['name']} »", $id);
    }
    json_response(['members' => project_members($id)]);
}

// ----------------------------------------------------------------- outils

function validate_project(Validator $v, bool $creating): array
{
    $data = [
        'name' => $v->string('name', 'Le nom du projet', 150, $creating, 3),
        'description' => $v->string('description', 'La description', 5000, false),
        'start_date' => $v->date('start_date', 'La date de début', $creating),
        'end_date' => $v->date('end_date', 'La date de fin prévue', $creating),
        'status' => $v->choice('status', 'Le statut', ['planned', 'active', 'on_hold', 'completed'], false),
    ];
    if ($creating && $data['description'] === null) {
        $data['description'] = '';
    }
    if ($data['start_date'] && $data['end_date'] && $data['end_date'] < $data['start_date']) {
        $v->addError('end_date', 'La date de fin doit être postérieure ou égale à la date de début.');
    }
    return $data;
}

/** Projet visible par l'utilisateur (sinon 404/403). */
function find_project_for_user(int $id, array $user): array
{
    $project = fetch_one('SELECT ' . PROJECT_COLUMNS . ' FROM projects p JOIN users m ON m.id = p.manager_id WHERE p.id = ?', [$id]);
    if ($project === null) {
        fail('Projet introuvable.', 404);
    }
    if (is_manager($user)) {
        if ((int) $project['manager_id'] !== (int) $user['id']) {
            fail("Vous n'êtes pas le manager responsable de ce projet.", 403);
        }
    } elseif (fetch_value('SELECT COUNT(*) FROM project_members WHERE project_id = ? AND user_id = ?', [$id, $user['id']]) == 0) {
        fail("Vous ne participez pas à ce projet.", 403);
    }
    return $project;
}

/** Projet modifiable : dirigé par le manager et non archivé. */
function find_editable_project(int $id, array $manager): array
{
    $project = find_project_for_user($id, $manager);
    if ($project['status'] === 'archived') {
        fail('Ce projet est archivé : il est en lecture seule.', 409);
    }
    return $project;
}

function project_members(int $projectId): array
{
    return fetch_all("SELECT u.id, u.first_name, u.last_name, u.email, u.job_title, u.department, u.status, pm.added_at,
                             (SELECT COUNT(*) FROM tasks t WHERE t.project_id = pm.project_id AND t.assignee_id = u.id
                                                           AND t.status <> 'done') AS open_tasks
                      FROM project_members pm JOIN users u ON u.id = pm.user_id
                      WHERE pm.project_id = ? ORDER BY u.last_name, u.first_name", [$projectId]);
}

/** Vérifie que les identifiants correspondent à des employés actifs. */
function check_employees(array $ids): array
{
    $employees = [];
    foreach ($ids as $id) {
        $row = fetch_one("SELECT u.id, u.first_name, u.last_name FROM users u JOIN roles r ON r.id = u.role_id
                          WHERE u.id = ? AND r.code = 'employee' AND u.status = 'active'", [$id]);
        if ($row === null) {
            fail("L'utilisateur #$id n'est pas un employé actif.", 422, ['member_ids' => 'Employé invalide.']);
        }
        $employees[] = $row;
    }
    return $employees;
}

function add_member(int $projectId, array $employee, array $manager, string $projectName): void
{
    query('INSERT INTO project_members (project_id, user_id) VALUES (?, ?)', [$projectId, $employee['id']]);
    log_activity($manager['id'], 'member_added', full_name($employee) . " ajouté au projet « $projectName »", $projectId);
    notify((int) $employee['id'], 'project_added', 'Nouveau projet', "Vous avez été ajouté au projet « $projectName ».", null, $projectId);
}
