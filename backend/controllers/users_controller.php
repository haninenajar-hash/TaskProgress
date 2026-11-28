<?php
// Gestion des comptes utilisateurs et des rôles (réservée aux managers).

function users_list(): void
{
    require_manager(current_user());
    $sql = 'SELECT ' . USER_COLUMNS . ',
                   (SELECT COUNT(*) FROM tasks t WHERE t.assignee_id = u.id AND t.status <> \'done\') AS open_tasks,
                   (SELECT COUNT(*) FROM tasks t WHERE t.assignee_id = u.id AND t.status <> \'done\'
                                                   AND t.due_date < CURDATE()) AS overdue_tasks
            FROM users u JOIN roles r ON r.id = u.role_id WHERE 1 = 1';
    $params = [];
    if ($role = query_string('role')) {
        $sql .= ' AND r.code = ?';
        $params[] = $role;
    }
    if ($status = query_string('status')) {
        $sql .= ' AND u.status = ?';
        $params[] = $status;
    }
    if ($q = query_string('q')) {
        $sql .= ' AND (u.first_name LIKE ? OR u.last_name LIKE ? OR u.email LIKE ? OR u.department LIKE ?)';
        $like = '%' . $q . '%';
        array_push($params, $like, $like, $like, $like);
    }
    $sql .= ' ORDER BY u.status, u.last_name, u.first_name';
    json_response(['users' => fetch_all($sql, $params)]);
}

function users_show(int $id): void
{
    require_manager(current_user());
    $user = find_user($id);
    $user['projects'] = fetch_all('SELECT p.id, p.name, p.status FROM project_members pm
                                   JOIN projects p ON p.id = pm.project_id
                                   WHERE pm.user_id = ? ORDER BY p.status, p.name', [$id]);
    $user['workload'] = fetch_one("SELECT COUNT(*) AS total,
                                          CAST(COALESCE(SUM(status = 'done'), 0) AS SIGNED) AS done,
                                          CAST(COALESCE(SUM(status <> 'done'), 0) AS SIGNED) AS open,
                                          CAST(COALESCE(SUM(status <> 'done' AND due_date < CURDATE()), 0) AS SIGNED) AS overdue,
                                          CAST(ROUND(COALESCE(AVG(progress), 0)) AS SIGNED) AS progress
                                   FROM tasks WHERE assignee_id = ?", [$id]);
    json_response(['user' => $user]);
}

function users_create(): void
{
    $manager = current_user();
    require_manager($manager);
    $v = new Validator(request_body());
    $firstName = $v->string('first_name', 'Le prénom', 60);
    $lastName = $v->string('last_name', 'Le nom', 60);
    $email = $v->email('email');
    $password = $v->password('password');
    $jobTitle = $v->string('job_title', 'La fonction', 100, false) ?? '';
    $department = $v->string('department', 'Le département', 100, false) ?? '';
    $role = $v->choice('role', 'Le rôle', ['manager', 'employee']);
    $v->check();

    if (fetch_value('SELECT COUNT(*) FROM users WHERE email = ?', [$email]) > 0) {
        fail('Un compte existe déjà avec cette adresse e-mail.', 409, ['email' => 'Adresse déjà utilisée.']);
    }
    query('INSERT INTO users (first_name, last_name, email, password_hash, job_title, department, role_id)
           VALUES (?, ?, ?, ?, ?, ?, (SELECT id FROM roles WHERE code = ?))',
        [$firstName, $lastName, $email, password_hash($password, PASSWORD_BCRYPT), $jobTitle, $department, $role]);
    $id = last_id();
    log_activity($manager['id'], 'user_created', "Compte créé pour $firstName $lastName");
    json_response(['user' => find_user($id)], 201);
}

function users_update(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $current = find_user($id);
    $v = new Validator(request_body());
    $firstName = $v->string('first_name', 'Le prénom', 60, false);
    $lastName = $v->string('last_name', 'Le nom', 60, false);
    $email = $v->email('email', false);
    $jobTitle = $v->string('job_title', 'La fonction', 100, false);
    $department = $v->string('department', 'Le département', 100, false);
    $role = $v->choice('role', 'Le rôle', ['manager', 'employee'], false);
    $status = $v->choice('status', 'Le statut', ['active', 'inactive'], false);
    $password = $v->password('password', 'Le mot de passe', false);
    $v->check();

    if ($id === (int) $manager['id'] && (($role !== null && $role !== 'manager') || $status === 'inactive')) {
        fail('Vous ne pouvez pas retirer votre propre rôle de manager ni désactiver votre propre compte.', 422);
    }
    if ($email !== null && $email !== $current['email']
        && fetch_value('SELECT COUNT(*) FROM users WHERE email = ? AND id <> ?', [$email, $id]) > 0) {
        fail('Un compte existe déjà avec cette adresse e-mail.', 409, ['email' => 'Adresse déjà utilisée.']);
    }
    if ($role === 'employee' && $current['role'] === 'manager'
        && fetch_value("SELECT COUNT(*) FROM projects WHERE manager_id = ? AND status <> 'archived'", [$id]) > 0) {
        fail('Ce manager est responsable de projets en cours : réaffectez-les avant de changer son rôle.', 409);
    }

    $fields = [];
    $params = [];
    foreach (['first_name' => $firstName, 'last_name' => $lastName, 'email' => $email,
              'job_title' => $jobTitle, 'department' => $department, 'status' => $status] as $column => $value) {
        if ($value !== null) {
            $fields[] = "$column = ?";
            $params[] = $value;
        }
    }
    if ($role !== null) {
        $fields[] = 'role_id = (SELECT id FROM roles WHERE code = ?)';
        $params[] = $role;
    }
    if ($password !== null) {
        $fields[] = 'password_hash = ?';
        $params[] = password_hash($password, PASSWORD_BCRYPT);
    }
    if ($fields) {
        $params[] = $id;
        query('UPDATE users SET ' . implode(', ', $fields) . ' WHERE id = ?', $params);
    }
    if ($status === 'inactive' || $password !== null) {
        query('DELETE FROM user_sessions WHERE user_id = ?', [$id]);
    }
    if ($role !== null && $role !== $current['role']) {
        log_activity($manager['id'], 'role_changed', 'Rôle de ' . full_name($current) . ' modifié', null, null, $current['role'], $role);
    }
    if ($status !== null && $status !== $current['status']) {
        log_activity($manager['id'], 'user_status_changed', 'Statut du compte de ' . full_name($current) . ' modifié', null, null, $current['status'], $status);
    }
    json_response(['user' => find_user($id)]);
}

function roles_list(): void
{
    require_manager(current_user());
    $roles = fetch_all('SELECT r.id, r.code, r.label, r.description,
                               (SELECT COUNT(*) FROM users u WHERE u.role_id = r.id) AS users_count
                        FROM roles r ORDER BY r.id');
    $permissions = [
        'manager' => ['Créer, modifier et archiver des projets', 'Créer et attribuer des tâches',
                      'Valider ou refuser les livrables', 'Consulter les statistiques de l\'équipe',
                      'Gérer les comptes et les rôles'],
        'employee' => ['Consulter ses projets et ses tâches', 'Mettre à jour le statut et l\'avancement',
                       'Déposer des livrables', 'Commenter ses tâches', 'Consulter ses statistiques'],
    ];
    foreach ($roles as &$role) {
        $role['permissions'] = $permissions[$role['code']] ?? [];
    }
    json_response(['roles' => $roles]);
}

function find_user(int $id): array
{
    $user = fetch_one('SELECT ' . USER_COLUMNS . ' FROM users u JOIN roles r ON r.id = u.role_id WHERE u.id = ?', [$id]);
    if ($user === null) {
        fail('Utilisateur introuvable.', 404);
    }
    return $user;
}
