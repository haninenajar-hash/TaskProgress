<?php
// Authentification par jeton (Bearer) et contrôle des rôles.

const USER_COLUMNS = 'u.id, u.first_name, u.last_name, u.email, u.job_title, u.department, u.status,
                      u.created_at, u.last_login_at, r.id AS role_id, r.code AS role, r.label AS role_label';

/** Crée une session et retourne le jeton en clair (il n'est jamais stocké tel quel). */
function create_session(int $userId): string
{
    $token = bin2hex(random_bytes(32));
    query('DELETE FROM user_sessions WHERE expires_at < NOW()');
    query('INSERT INTO user_sessions (user_id, token_hash, expires_at)
           VALUES (?, ?, DATE_ADD(NOW(), INTERVAL ? DAY))',
        [$userId, hash('sha256', $token), (int) config('session_days')]);
    return $token;
}

function bearer_token(): ?string
{
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if ($header === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $name => $value) {
            if (strtolower($name) === 'authorization') {
                $header = $value;
            }
        }
    }
    if (preg_match('/^Bearer\s+([a-f0-9]{64})$/i', trim($header), $m)) {
        return strtolower($m[1]);
    }
    return null;
}

/** Utilisateur connecté (session valide et compte actif), sinon erreur 401. */
function current_user(): array
{
    static $user = null;
    if ($user !== null) {
        return $user;
    }
    $token = bearer_token();
    if ($token === null) {
        fail('Authentification requise.', 401);
    }
    $user = fetch_one('SELECT ' . USER_COLUMNS . '
                       FROM user_sessions s
                       JOIN users u ON u.id = s.user_id
                       JOIN roles r ON r.id = u.role_id
                       WHERE s.token_hash = ? AND s.expires_at > NOW() AND u.status = \'active\'',
        [hash('sha256', $token)]);
    if ($user === null) {
        fail('Session expirée ou invalide. Veuillez vous reconnecter.', 401);
    }
    return $user;
}

function is_manager(array $user): bool
{
    return $user['role'] === 'manager';
}

/** Bloque toute action réservée aux managers, quelle que soit l'interface utilisée. */
function require_manager(array $user): void
{
    if (!is_manager($user)) {
        fail('Action réservée aux managers.', 403);
    }
}

function full_name(array $row, string $prefix = ''): string
{
    return trim(($row[$prefix . 'first_name'] ?? '') . ' ' . ($row[$prefix . 'last_name'] ?? ''));
}
