<?php
// Tests de bout en bout de l'API TaskProgress (scénarios métier, CRUD, autorisations).
//
// Prérequis : base réinitialisée avec database/03_seed.sql et serveur lancé :
//   php -S 127.0.0.1:8000 -t public public/index.php        (depuis backend/)
// Exécution :
//   php tests/api_test.php [http://127.0.0.1:8000/api]
//
// Le script modifie les données : réexécutez 03_seed.sql ensuite pour revenir à l'état de démonstration.

$base = $argv[1] ?? 'http://127.0.0.1:8000/api';
$passed = 0;
$failed = 0;
const PASSWORD = 'Demo2026!';

function request(string $method, string $path, ?string $token = null, ?array $json = null, ?array $multipart = null): array
{
    global $base;
    $ch = curl_init($base . $path);
    $headers = ['Accept: application/json'];
    if ($token !== null) {
        $headers[] = 'Authorization: Bearer ' . $token;
    }
    curl_setopt_array($ch, [CURLOPT_CUSTOMREQUEST => $method, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 30]);
    if ($json !== null) {
        $headers[] = 'Content-Type: application/json';
        curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($json));
    }
    if ($multipart !== null) {
        curl_setopt($ch, CURLOPT_POSTFIELDS, $multipart);
    }
    curl_setopt($ch, CURLOPT_HTTPHEADER, $headers);
    $raw = curl_exec($ch);
    $status = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);
    if ($raw === false) {
        fwrite(STDERR, "Serveur injoignable : $base\n");
        exit(2);
    }
    $data = json_decode($raw, true);
    return [$status, $data ?? $raw];
}

function check(string $label, bool $condition, $detail = ''): void
{
    global $passed, $failed;
    if ($condition) {
        $passed++;
        echo "  [OK]    $label\n";
    } else {
        $failed++;
        echo "  [ECHEC] $label " . (is_string($detail) ? $detail : json_encode($detail, JSON_UNESCAPED_UNICODE)) . "\n";
    }
}

function login(string $email): string
{
    [$status, $data] = request('POST', '/auth/login', null, ['email' => $email, 'password' => PASSWORD]);
    check("connexion $email", $status === 200 && isset($data['token']), $data);
    return $data['token'] ?? '';
}

function temp_file(string $name, string $content): CURLFile
{
    $path = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'tp_' . bin2hex(random_bytes(4)) . '_' . $name;
    file_put_contents($path, $content);
    return new CURLFile($path, 'application/octet-stream', $name);
}

function has_notification(string $token, string $type, int $taskId): bool
{
    [, $data] = request('GET', '/notifications', $token);
    foreach ($data['notifications'] ?? [] as $n) {
        if ($n['type'] === $type && (int) $n['task_id'] === $taskId) {
            return true;
        }
    }
    return false;
}

$pdf = file_get_contents(__DIR__ . '/../../database/demo_files/demo-guide-style-v1.pdf');
$today = date('Y-m-d');
$in10 = date('Y-m-d', strtotime('+10 days'));
$in30 = date('Y-m-d', strtotime('+30 days'));

echo "\n== Authentification et sécurité ==\n";
[$s] = request('GET', '/dashboard');
check('sans jeton -> 401', $s === 401);
[$s] = request('GET', '/dashboard', str_repeat('a', 64));
check('jeton inconnu -> 401', $s === 401);
[$s] = request('POST', '/auth/login', null, ['email' => 'sami.benali@taskprogress.test', 'password' => 'mauvais123']);
check('mauvais mot de passe -> 401', $s === 401);
[$s] = request('POST', '/auth/login', null, ['email' => 'mehdi.saidi@taskprogress.test', 'password' => PASSWORD]);
check('compte désactivé -> 403', $s === 403);
$manager = login('sami.benali@taskprogress.test');
$otherManager = login('leila.mansouri@taskprogress.test');
$employee = login('yassine.trabelsi@taskprogress.test');
$colleague = login('karim.haddad@taskprogress.test');
[$s, $d] = request('GET', '/auth/me', $employee);
check('profil employé : rôle employee', $s === 200 && $d['user']['role'] === 'employee', $d);
check("le hash du mot de passe n'est jamais renvoyé", !isset($d['user']['password_hash']));

echo "\n== Autorisations (contrôlées côté serveur) ==\n";
[$s] = request('POST', '/projects', $employee, ['name' => 'Projet pirate', 'start_date' => $today, 'end_date' => $in30]);
check('employé : créer un projet -> 403', $s === 403);
[$s] = request('GET', '/users', $employee);
check('employé : liste des comptes -> 403', $s === 403);
[$s] = request('PUT', '/users/3', $employee, ['role' => 'manager']);
check("employé : s'attribuer le rôle manager -> 403", $s === 403);
[$s] = request('GET', '/tasks/2', $employee);
check("employé : tâche d'un collègue -> 403", $s === 403);
[$s] = request('PUT', '/tasks/3/progress', $employee, ['status' => 'done']);
check('employé : passer une tâche à Terminée -> 422', $s === 422);
[$s] = request('POST', '/deliverables/2/review', $employee, ['decision' => 'approved']);
check('employé : valider un livrable -> 403', $s === 403);
[$s] = request('GET', '/deliverables/2/download', $colleague);
check("employé : télécharger le livrable d'un autre -> 403", $s === 403);
[$s] = request('GET', '/projects/1', $otherManager);
check("manager : projet d'un autre manager -> 403", $s === 403);
[$s, $d] = request('GET', '/users?q=' . rawurlencode("' OR 1=1 -- "), $manager);
check('injection SQL dans la recherche : aucun résultat, aucune erreur', $s === 200 && count($d['users']) === 0, $d);

echo "\n== Scénario 1 : le manager crée un projet, ajoute des employés et attribue une tâche ==\n";
[$s, $d] = request('POST', '/projects', $manager, ['name' => 'Application RH', 'description' => 'Gestion des congés',
    'start_date' => $today, 'end_date' => $in30, 'member_ids' => [3]]);
check('création du projet (201)', $s === 201, $d);
$projectId = (int) ($d['project']['id'] ?? 0);
[$s, $d] = request('POST', "/projects/$projectId/members", $manager, ['user_id' => 4]);
check('ajout d\'un second membre', $s === 201 && count($d['members']) === 2, $d);
[$s] = request('POST', "/projects/$projectId/members", $manager, ['user_id' => 4]);
check('membre en double -> 409', $s === 409);
[$s] = request('POST', "/projects", $manager, ['name' => 'Dates', 'start_date' => $in30, 'end_date' => $today]);
check('projet avec fin avant début -> 422', $s === 422);
[$s, $d] = request('POST', '/tasks', $manager, ['project_id' => $projectId, 'title' => 'Formulaire de demande de congé',
    'description' => 'Créer le formulaire et sa validation.', 'assignee_id' => 3, 'priority' => 'high',
    'start_date' => $today, 'due_date' => $in10, 'expected_deliverables' => 'Rapport PDF']);
check('création de la tâche (201)', $s === 201, $d);
$taskId = (int) ($d['task']['id'] ?? 0);
[$s] = request('POST', '/tasks', $manager, ['project_id' => $projectId, 'title' => 'Tâche invalide', 'assignee_id' => 6,
    'start_date' => $today, 'due_date' => $in10]);
check('attribution à un non-membre -> 422', $s === 422);
[$s] = request('POST', '/tasks', $manager, ['project_id' => $projectId, 'title' => 'Échéance invalide', 'assignee_id' => 3,
    'start_date' => $in10, 'due_date' => $today]);
check('échéance avant la date de début -> 422', $s === 422);
check("notification d'attribution reçue par l'employé", has_notification($employee, 'task_assigned', $taskId));

echo "\n== Scénario 2 : l'employé consulte, met à jour et dépose un livrable ==\n";
[$s, $d] = request('GET', '/tasks', $employee);
$ids = array_map(function ($t) { return (int) $t['id']; }, $d['tasks'] ?? []);
check('la nouvelle tâche apparaît dans « Mes tâches »', in_array($taskId, $ids, true));
[$s, $d] = request('PUT', "/tasks/$taskId/progress", $employee, ['status' => 'in_progress', 'progress' => 50, 'comment' => 'Formulaire en cours.']);
check('mise à jour statut + avancement', $s === 200 && $d['task']['status'] === 'in_progress' && (int) $d['task']['progress'] === 50, $d);
[$s] = request('PUT', "/tasks/$taskId/progress", $employee, ['progress' => 150]);
check('avancement 150 % -> 422', $s === 422);
[$s] = request('POST', "/tasks/$taskId/deliverables", $employee, null, ['file' => temp_file('virus.exe', 'MZ...')]);
check('fichier .exe refusé -> 422', $s === 422);
[$s] = request('POST', "/tasks/$taskId/deliverables", $employee, null, ['file' => temp_file('faux.pdf', 'texte brut')]);
check('faux PDF (contenu texte) refusé -> 422', $s === 422);
[$s] = request('POST', "/tasks/$taskId/deliverables", $colleague, null, ['file' => temp_file('rapport.pdf', $pdf)]);
check('dépôt par un autre employé -> 403', $s === 403);
[$s, $d] = request('POST', "/tasks/$taskId/deliverables", $employee, null, ['file' => temp_file('rapport_conges_v1.pdf', $pdf), 'note' => 'Première version']);
check('dépôt du livrable PDF (201)', $s === 201 && $d['deliverable']['task_status'] === 'pending_review', $d);
check("le nom de stockage interne n'est pas exposé", !isset($d['deliverable']['stored_name']));
$deliverableId = (int) ($d['deliverable']['id'] ?? 0);
[$s] = request('POST', "/tasks/$taskId/deliverables", $employee, null, ['file' => temp_file('encore.pdf', $pdf)]);
check('second dépôt pendant la validation -> 409', $s === 409);

echo "\n== Scénario 3 : le manager consulte le document et demande une correction ==\n";
check('notification « livrable à valider » reçue par le manager', has_notification($manager, 'deliverable_submitted', $taskId));
[$s, $d] = request('GET', '/deliverables', $manager);
$pending = array_map(function ($x) { return (int) $x['id']; }, $d['deliverables'] ?? []);
check('le livrable est dans la liste à valider', in_array($deliverableId, $pending, true));
[$s, $raw] = request('GET', "/deliverables/$deliverableId/download", $manager);
check('téléchargement : fichier identique', $s === 200 && $raw === $pdf);
[$s] = request('POST', "/deliverables/$deliverableId/review", $manager, ['decision' => 'correction_requested']);
check('demande de correction sans commentaire -> 422', $s === 422);
[$s, $d] = request('POST', "/deliverables/$deliverableId/review", $manager, ['decision' => 'correction_requested', 'comment' => 'Ajouter la validation des dates.']);
check('demande de correction enregistrée', $s === 200 && $d['deliverable']['status'] === 'correction_requested', $d);
[$s] = request('POST', "/deliverables/$deliverableId/review", $manager, ['decision' => 'approved']);
check('livrable déjà traité -> 409', $s === 409);

echo "\n== Scénario 4 : l'employé consulte le résultat et corrige ==\n";
check('notification « correction demandée » reçue', has_notification($employee, 'correction_requested', $taskId));
[$s, $d] = request('GET', "/tasks/$taskId", $employee);
check('la tâche est « À corriger » avec le commentaire du manager', $d['task']['status'] === 'to_fix'
    && $d['task']['deliverables'][0]['reviews'][0]['comment'] === 'Ajouter la validation des dates.', $d['task']['status'] ?? $d);
[$s] = request('PUT', "/tasks/$taskId/progress", $employee, ['status' => 'in_progress', 'progress' => 90]);
check('reprise de la tâche (90 %)', $s === 200);
[$s, $d] = request('POST', "/tasks/$taskId/deliverables", $employee, null, ['file' => temp_file('rapport_conges_v2.pdf', $pdf)]);
check('dépôt de la version 2', $s === 201 && (int) $d['deliverable']['version'] === 2, $d);
$deliverable2 = (int) ($d['deliverable']['id'] ?? 0);
[$s, $d] = request('POST', "/deliverables/$deliverable2/review", $manager, ['decision' => 'approved', 'comment' => 'Parfait.']);
check('validation par le manager', $s === 200 && $d['deliverable']['task_status'] === 'done', $d);
[$s, $d] = request('GET', "/tasks/$taskId", $employee);
check('tâche terminée à 100 % après validation', $d['task']['status'] === 'done' && (int) $d['task']['progress'] === 100);
check('historique : dépôts, revues et changements de statut tracés', count($d['task']['history']) >= 8, count($d['task']['history'] ?? []));
check('notification « livrable validé » reçue', has_notification($employee, 'deliverable_approved', $taskId));
[$s] = request('PUT', "/tasks/$taskId/progress", $employee, ['progress' => 10]);
check('tâche validée non modifiable par l\'employé -> 409', $s === 409);

echo "\n== Scénario 5 : les dashboards reflètent les données réelles ==\n";
$config = require __DIR__ . '/../config.php';
$pdo = new PDO("mysql:host={$config['db_host']};port={$config['db_port']};dbname={$config['db_name']};charset=utf8mb4", $config['db_user'], $config['db_pass']);
$expected = $pdo->query("SELECT COUNT(*) total, SUM(t.status='done') done, SUM(t.due_date < CURDATE() AND t.status <> 'done') overdue
                         FROM tasks t JOIN projects p ON p.id = t.project_id WHERE p.manager_id = 1 AND p.status <> 'archived'")->fetch(PDO::FETCH_ASSOC);
[$s, $d] = request('GET', '/dashboard', $manager);
$c = $d['dashboard']['counts'];
check('manager : total des tâches = base', (int) $c['total_tasks'] === (int) $expected['total'], [$c['total_tasks'], $expected['total']]);
check('manager : tâches terminées = base', (int) $c['done'] === (int) $expected['done']);
check('manager : tâches en retard = base', (int) $c['overdue'] === (int) $expected['overdue']);
check('manager : 3 projets actifs (2 + le nouveau)', (int) $c['active_projects'] === 3, $c);
check('manager : répartition par statut = total', array_sum($d['dashboard']['by_status']) === (int) $c['total_tasks']);
$mine = $pdo->query("SELECT COUNT(*) total, SUM(t.status='done') done FROM tasks t JOIN projects p ON p.id = t.project_id
                     WHERE t.assignee_id = 3 AND p.status <> 'archived'")->fetch(PDO::FETCH_ASSOC);
[$s, $d] = request('GET', '/dashboard', $employee);
check('employé : tâches attribuées = base', (int) $d['dashboard']['counts']['assigned'] === (int) $mine['total']);
check('employé : tâches terminées = base (dont la nouvelle)', (int) $d['dashboard']['counts']['done'] === (int) $mine['done'] && (int) $mine['done'] >= 1);
check('employé : activité récente non vide', count($d['dashboard']['activity']) > 0);

echo "\n== CRUD complémentaires ==\n";
[$s, $d] = request('PUT', "/projects/$projectId", $manager, ['name' => 'Application RH (v2)', 'status' => 'on_hold']);
check('modification du projet', $s === 200 && $d['project']['name'] === 'Application RH (v2)', $d);
[$s] = request('DELETE', "/projects/$projectId/members/3", $manager);
check('retrait d\'un membre (aucune tâche ouverte)', $s === 200);
[$s] = request('DELETE', "/projects/$projectId", $manager);
check('suppression d\'un projet contenant des tâches -> 409', $s === 409);
[$s, $d] = request('POST', '/tasks', $manager, ['project_id' => 1, 'title' => 'Tâche à supprimer', 'assignee_id' => 4,
    'start_date' => $today, 'due_date' => $in10]);
[$s] = request('DELETE', '/tasks/' . (int) $d['task']['id'], $manager);
check('suppression d\'une tâche', $s === 200);
[$s] = request('POST', "/projects/$projectId/archive", $manager);
check('archivage du projet', $s === 200);
[$s] = request('PUT', "/projects/$projectId", $manager, ['name' => 'Interdit']);
check('projet archivé en lecture seule -> 409', $s === 409);
[$s, $d] = request('POST', '/projects', $manager, ['name' => 'Projet vide', 'start_date' => $today, 'end_date' => $in10]);
[$s] = request('DELETE', '/projects/' . (int) $d['project']['id'], $manager);
check('suppression d\'un projet vide', $s === 200);

[$s, $d] = request('POST', '/users', $manager, ['first_name' => 'Ines', 'last_name' => 'Kefi', 'email' => 'ines.kefi@taskprogress.test',
    'password' => 'Bienvenue2026', 'job_title' => 'Développeuse', 'department' => 'Informatique', 'role' => 'employee']);
check('création d\'un compte employé', $s === 201, $d);
$newUser = (int) ($d['user']['id'] ?? 0);
[$s] = request('POST', '/users', $manager, ['first_name' => 'X', 'last_name' => 'Y', 'email' => 'ines.kefi@taskprogress.test',
    'password' => 'Bienvenue2026', 'role' => 'employee']);
check('e-mail déjà utilisé -> 409', $s === 409);
[$s] = request('POST', '/users', $manager, ['first_name' => 'X', 'last_name' => 'Y', 'email' => 'x@taskprogress.test',
    'password' => 'court', 'role' => 'employee']);
check('mot de passe trop faible -> 422', $s === 422);
$hash = $pdo->query("SELECT password_hash FROM users WHERE id = $newUser")->fetchColumn();
check('mot de passe stocké haché (bcrypt)', strpos($hash, '$2y$') === 0 && $hash !== 'Bienvenue2026');
[$s, $d] = request('POST', '/auth/login', null, ['email' => 'ines.kefi@taskprogress.test', 'password' => 'Bienvenue2026']);
check('connexion du nouveau compte', $s === 200);
$newToken = $d['token'] ?? '';
[$s] = request('PUT', "/users/$newUser", $manager, ['status' => 'inactive']);
check('désactivation du compte', $s === 200);
[$s] = request('GET', '/auth/me', $newToken);
check('session du compte désactivé révoquée -> 401', $s === 401);
[$s] = request('PUT', '/users/1', $manager, ['role' => 'employee']);
check('le manager ne peut pas retirer son propre rôle -> 422', $s === 422);
[$s, $d] = request('GET', '/roles', $manager);
check('liste des rôles avec permissions', $s === 200 && count($d['roles']) === 2 && count($d['roles'][0]['permissions']) > 0);
[$s] = request('PUT', '/auth/password', $employee, ['current_password' => 'mauvais', 'new_password' => 'Nouveau2026']);
check('changement de mot de passe avec mauvais mot de passe actuel -> 422', $s === 422);
[$s] = request('POST', '/notifications/read-all', $employee);
[$s, $d] = request('GET', '/notifications/unread-count', $employee);
check('toutes les notifications marquées comme lues', $s === 200 && $d['unread'] === 0, $d);
[$s] = request('POST', '/auth/logout', $employee);
[$s2] = request('GET', '/auth/me', $employee);
check('déconnexion : le jeton est révoqué', $s === 200 && $s2 === 401);

echo "\nRésultat : $passed réussis, $failed échoués\n";
exit($failed === 0 ? 0 : 1);
