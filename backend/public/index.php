<?php
// Point d'entrée unique de l'API TaskProgress : lit la méthode et le chemin,
// appelle le contrôleur correspondant et transforme les erreurs en JSON.
//
// Lancement en développement (depuis le dossier backend) :
//   php -S 127.0.0.1:8000 -t public public/index.php

date_default_timezone_set('Africa/Tunis');

require __DIR__ . '/../lib/response.php';
require __DIR__ . '/../lib/db.php';
require __DIR__ . '/../lib/validation.php';
require __DIR__ . '/../lib/auth.php';
require __DIR__ . '/../lib/activity.php';
foreach (glob(__DIR__ . '/../controllers/*.php') as $controller) {
    require $controller;
}

// [méthode, chemin (les {id} deviennent des paramètres entiers), fonction]
const ROUTES = [
    ['GET',    '/health',                          'health'],
    ['POST',   '/auth/login',                      'auth_login'],
    ['POST',   '/auth/logout',                     'auth_logout'],
    ['GET',    '/auth/me',                         'auth_me'],
    ['PUT',    '/auth/password',                   'auth_change_password'],

    ['GET',    '/dashboard',                       'dashboard'],
    ['GET',    '/activity',                        'activity_list'],

    ['GET',    '/users',                           'users_list'],
    ['POST',   '/users',                           'users_create'],
    ['GET',    '/users/{id}',                      'users_show'],
    ['PUT',    '/users/{id}',                      'users_update'],
    ['GET',    '/roles',                           'roles_list'],

    ['GET',    '/projects',                        'projects_list'],
    ['POST',   '/projects',                        'projects_create'],
    ['GET',    '/projects/{id}',                   'projects_show'],
    ['PUT',    '/projects/{id}',                   'projects_update'],
    ['DELETE', '/projects/{id}',                   'projects_delete'],
    ['POST',   '/projects/{id}/archive',           'projects_archive'],
    ['POST',   '/projects/{id}/members',           'projects_add_member'],
    ['DELETE', '/projects/{id}/members/{id}',      'projects_remove_member'],

    ['GET',    '/tasks',                           'tasks_list'],
    ['POST',   '/tasks',                           'tasks_create'],
    ['GET',    '/tasks/{id}',                      'tasks_show'],
    ['PUT',    '/tasks/{id}',                      'tasks_update'],
    ['DELETE', '/tasks/{id}',                      'tasks_delete'],
    ['PUT',    '/tasks/{id}/progress',             'tasks_progress'],
    ['POST',   '/tasks/{id}/comments',             'tasks_add_comment'],
    ['POST',   '/tasks/{id}/deliverables',         'deliverables_upload'],

    ['GET',    '/deliverables',                    'deliverables_list'],
    ['GET',    '/deliverables/{id}',               'deliverables_show'],
    ['GET',    '/deliverables/{id}/download',      'deliverables_download'],
    ['POST',   '/deliverables/{id}/review',        'deliverables_review'],

    ['GET',    '/notifications',                   'notifications_list'],
    ['GET',    '/notifications/unread-count',      'notifications_unread'],
    ['POST',   '/notifications/read-all',          'notifications_mark_all_read'],
    ['POST',   '/notifications/{id}/read',         'notifications_mark_read'],
];

function health(): void
{
    fetch_value('SELECT 1');
    json_response(['status' => 'ok', 'database' => 'connected']);
}

function dispatch(string $method, string $path): void
{
    $pathFound = false;
    foreach (ROUTES as [$routeMethod, $pattern, $handler]) {
        $regex = '#^' . str_replace('{id}', '(\d+)', $pattern) . '$#';
        if (!preg_match($regex, $path, $matches)) {
            continue;
        }
        $pathFound = true;
        if ($routeMethod === $method) {
            $args = array_map('intval', array_slice($matches, 1));
            $handler(...$args);
            return;
        }
    }
    fail($pathFound ? 'Méthode non autorisée.' : 'Ressource introuvable.', $pathFound ? 405 : 404);
}

try {
    $path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
    $path = preg_replace('#^.*?/api#', '', $path, 1);   // fonctionne aussi derrière Apache (…/public/index.php/api/…)
    dispatch($_SERVER['REQUEST_METHOD'], rtrim($path, '/') ?: '/');
} catch (ApiException $e) {
    if (db_in_transaction()) {
        db()->rollBack();
    }
    $body = ['error' => $e->getMessage()];
    if ($e->errors) {
        $body['errors'] = $e->errors;
    }
    json_response($body, $e->status);
} catch (Throwable $e) {
    if (db_in_transaction()) {
        db()->rollBack();
    }
    // Le détail technique reste dans le journal du serveur, jamais dans la réponse.
    error_log('[TaskProgress] ' . get_class($e) . ': ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
    $message = $e instanceof PDOException
        ? 'La base de données est indisponible ou a refusé l\'opération.'
        : 'Erreur interne du serveur.';
    json_response(['error' => $message], 500);
}

function db_in_transaction(): bool
{
    try {
        return db()->inTransaction();
    } catch (Throwable $e) {
        return false;
    }
}
