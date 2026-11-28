<?php
// Dépôt, téléchargement et validation des livrables.

/** Extensions acceptées et types MIME réels correspondants (détectés avec finfo). */
const ALLOWED_FILES = [
    'pdf' => ['application/pdf'],
    'docx' => ['application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/zip', 'application/octet-stream'],
    'xlsx' => ['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'application/zip', 'application/octet-stream'],
    'png' => ['image/png'],
    'jpg' => ['image/jpeg'],
    'jpeg' => ['image/jpeg'],
];

const DELIVERABLE_MIME = [
    'pdf' => 'application/pdf',
    'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'png' => 'image/png',
    'jpg' => 'image/jpeg',
    'jpeg' => 'image/jpeg',
];

/** Dépôt d'un fichier (multipart/form-data, champ « file ») par l'employé responsable. */
function deliverables_upload(int $taskId): void
{
    $user = current_user();
    $task = find_task_for_user($taskId, $user);
    if ((int) $task['assignee_id'] !== (int) $user['id']) {
        fail("Seul l'employé responsable de la tâche peut déposer un livrable.", 403);
    }
    ensure_project_writable($task);
    if ($task['status'] === 'done') {
        fail('Cette tâche est déjà validée.', 409);
    }
    if ($task['status'] === 'pending_review') {
        fail('Un livrable est déjà en attente de validation pour cette tâche.', 409);
    }

    $file = $_FILES['file'] ?? null;
    if ($file === null || ($file['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_NO_FILE) {
        fail('Aucun fichier reçu.', 422, ['file' => 'Sélectionnez un fichier.']);
    }
    if ($file['error'] === UPLOAD_ERR_INI_SIZE || $file['error'] === UPLOAD_ERR_FORM_SIZE
        || $file['size'] > config('max_upload_bytes')) {
        fail('Le fichier dépasse la taille maximale de 10 Mo.', 422, ['file' => 'Fichier trop volumineux.']);
    }
    if ($file['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($file['tmp_name'])) {
        fail("Le fichier n'a pas pu être reçu. Réessayez.", 400);
    }
    if ($file['size'] === 0) {
        fail('Le fichier est vide.', 422, ['file' => 'Fichier vide.']);
    }

    $originalName = basename(str_replace('\\', '/', (string) $file['name']));
    $extension = strtolower(pathinfo($originalName, PATHINFO_EXTENSION));
    if (!isset(ALLOWED_FILES[$extension])) {
        fail('Format non accepté. Formats autorisés : PDF, DOCX, XLSX, PNG, JPG.', 422, ['file' => 'Format non accepté.']);
    }
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file['tmp_name']);
    if (!in_array($mime, ALLOWED_FILES[$extension], true)) {
        fail("Le contenu du fichier ne correspond pas à son extension .$extension.", 422, ['file' => 'Fichier invalide.']);
    }

    $note = trim((string) ($_POST['note'] ?? ''));
    if (mb_strlen($note) > 2000) {
        fail('La note ne doit pas dépasser 2000 caractères.', 422, ['note' => 'Note trop longue.']);
    }

    // Nom de stockage aléatoire : le nom choisi par l'utilisateur n'est jamais utilisé sur le disque.
    $storedName = bin2hex(random_bytes(16)) . '.' . $extension;
    $dir = config('upload_dir');
    if (!is_dir($dir) && !mkdir($dir, 0750, true)) {
        fail('Stockage des fichiers indisponible.', 500);
    }
    if (!move_uploaded_file($file['tmp_name'], $dir . '/' . $storedName)) {
        fail("Le fichier n'a pas pu être enregistré.", 500);
    }

    $version = (int) fetch_value('SELECT COUNT(*) FROM deliverables WHERE task_id = ?', [$taskId]) + 1;
    $projectId = (int) $task['project_id'];
    try {
        db()->beginTransaction();
        query('INSERT INTO deliverables (task_id, uploaded_by, original_name, stored_name, mime_type, size_bytes, version, note)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
            [$taskId, $user['id'], mb_substr($originalName, 0, 255), $storedName, DELIVERABLE_MIME[$extension], $file['size'], $version, $note]);
        $deliverableId = last_id();
        query("UPDATE tasks SET status = 'pending_review' WHERE id = ?", [$taskId]);
        log_activity($user['id'], 'deliverable_submitted', "Livrable $originalName déposé (v$version)", $projectId, $taskId, null, "v$version");
        log_activity($user['id'], 'status_changed', "Statut de « {$task['title']} » : " . status_label('pending_review'),
            $projectId, $taskId, $task['status'], 'pending_review');
        notify((int) $task['manager_id'], 'deliverable_submitted', 'Livrable à valider',
            full_name($user) . " a déposé un livrable pour « {$task['title']} ».", $taskId, $projectId);
        db()->commit();
    } catch (Throwable $e) {
        db()->rollBack();
        @unlink($dir . '/' . $storedName);
        throw $e;
    }
    json_response(['deliverable' => public_deliverable(find_deliverable($deliverableId))], 201);
}

/** Livrables des projets du manager (par défaut : en attente de validation). */
function deliverables_list(): void
{
    $user = current_user();
    $sql = "SELECT d.id, d.task_id, d.original_name, d.mime_type, d.size_bytes, d.version, d.status, d.note, d.submitted_at,
                   t.title AS task_title, t.due_date, p.id AS project_id, p.name AS project_name,
                   CONCAT(u.first_name, ' ', u.last_name) AS uploaded_by_name
            FROM deliverables d
            JOIN tasks t ON t.id = d.task_id
            JOIN projects p ON p.id = t.project_id
            JOIN users u ON u.id = d.uploaded_by ";
    $sql .= is_manager($user) ? 'WHERE p.manager_id = ?' : 'WHERE d.uploaded_by = ?';
    $params = [$user['id']];
    $status = query_string('status') ?? 'submitted';
    if ($status !== 'all') {
        $sql .= ' AND d.status = ?';
        $params[] = $status;
    }
    $sql .= ' ORDER BY d.submitted_at DESC';
    json_response(['deliverables' => fetch_all($sql, $params)]);
}

function deliverables_show(int $id): void
{
    $user = current_user();
    $deliverable = find_deliverable($id);
    find_task_for_user((int) $deliverable['task_id'], $user);
    json_response(['deliverable' => public_deliverable($deliverable)]);
}

/** Téléchargement du fichier après contrôle d'accès (le dossier n'est pas public). */
function deliverables_download(int $id): void
{
    $user = current_user();
    $deliverable = find_deliverable($id);
    find_task_for_user((int) $deliverable['task_id'], $user);
    $path = config('upload_dir') . '/' . $deliverable['stored_name'];
    if (!is_file($path)) {
        fail('Le fichier de ce livrable est introuvable sur le serveur.', 404);
    }
    header('Content-Type: ' . $deliverable['mime_type']);
    header('Content-Length: ' . filesize($path));
    header("Content-Disposition: attachment; filename=\"deliverable-$id\"; filename*=UTF-8''" . rawurlencode($deliverable['original_name']));
    header('X-Content-Type-Options: nosniff');
    readfile($path);
    exit;
}

/** Décision du manager : validation, refus ou demande de correction. */
function deliverables_review(int $id): void
{
    $manager = current_user();
    require_manager($manager);
    $deliverable = find_deliverable($id);
    $task = find_task_for_user((int) $deliverable['task_id'], $manager);
    ensure_project_writable($task);
    if ($deliverable['status'] !== 'submitted') {
        fail('Ce livrable a déjà été traité.', 409);
    }
    $v = new Validator(request_body());
    $decision = $v->choice('decision', 'La décision', ['approved', 'rejected', 'correction_requested']);
    $comment = $v->string('comment', 'Le commentaire', 2000, $decision !== null && $decision !== 'approved') ?? '';
    $v->check();

    $taskId = (int) $task['id'];
    $projectId = (int) $task['project_id'];
    $newStatus = $decision === 'approved' ? 'done' : 'to_fix';
    db()->beginTransaction();
    query('INSERT INTO deliverable_reviews (deliverable_id, reviewer_id, decision, comment) VALUES (?, ?, ?, ?)',
        [$id, $manager['id'], $decision, $comment]);
    query('UPDATE deliverables SET status = ? WHERE id = ?', [$decision, $id]);
    if ($newStatus === 'done') {
        query("UPDATE tasks SET status = 'done', progress = 100, completed_at = NOW() WHERE id = ?", [$taskId]);
    } else {
        query("UPDATE tasks SET status = 'to_fix', completed_at = NULL WHERE id = ?", [$taskId]);
    }
    $labels = ['approved' => 'validé', 'rejected' => 'refusé', 'correction_requested' => 'à corriger'];
    log_activity($manager['id'], 'deliverable_reviewed', "Livrable {$deliverable['original_name']} {$labels[$decision]}",
        $projectId, $taskId, 'submitted', $decision);
    log_activity($manager['id'], 'status_changed', "Statut de « {$task['title']} » : " . status_label($newStatus),
        $projectId, $taskId, $task['status'], $newStatus);

    $messages = [
        'approved' => ['deliverable_approved', 'Livrable validé', "Votre livrable pour « {$task['title']} » a été validé. La tâche est terminée."],
        'rejected' => ['deliverable_rejected', 'Livrable refusé', "Votre livrable pour « {$task['title']} » a été refusé : $comment"],
        'correction_requested' => ['correction_requested', 'Correction demandée', "Correction demandée sur « {$task['title']} » : $comment"],
    ];
    [$type, $title, $message] = $messages[$decision];
    notify((int) $deliverable['uploaded_by'], $type, $title, $message, $taskId, $projectId);
    db()->commit();
    json_response(['deliverable' => public_deliverable(find_deliverable($id))]);
}

function find_deliverable(int $id): array
{
    $deliverable = fetch_one("SELECT d.*, t.title AS task_title, t.status AS task_status, p.name AS project_name,
                                     CONCAT(u.first_name, ' ', u.last_name) AS uploaded_by_name
                              FROM deliverables d
                              JOIN tasks t ON t.id = d.task_id
                              JOIN projects p ON p.id = t.project_id
                              JOIN users u ON u.id = d.uploaded_by
                              WHERE d.id = ?", [$id]);
    if ($deliverable === null) {
        fail('Livrable introuvable.', 404);
    }
    $deliverable['reviews'] = fetch_all("SELECT r.id, r.decision, r.comment, r.reviewed_at,
                                                CONCAT(u.first_name, ' ', u.last_name) AS reviewer_name
                                         FROM deliverable_reviews r JOIN users u ON u.id = r.reviewer_id
                                         WHERE r.deliverable_id = ? ORDER BY r.reviewed_at DESC", [$id]);
    return $deliverable;
}

/** Version renvoyée à l'application : le nom de stockage interne n'est pas exposé. */
function public_deliverable(array $deliverable): array
{
    unset($deliverable['stored_name']);
    return $deliverable;
}
