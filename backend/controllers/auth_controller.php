<?php
// Connexion, déconnexion, profil courant et changement de mot de passe.

function auth_login(): void
{
    $v = new Validator(request_body());
    $email = $v->email('email');
    $password = $v->string('password', 'Le mot de passe', 255);
    $v->check();

    $row = fetch_one('SELECT u.id, u.password_hash, u.status FROM users u WHERE u.email = ?', [$email]);
    // Même message dans les deux cas : on ne révèle pas si l'e-mail existe.
    if ($row === null || !password_verify($password, $row['password_hash'])) {
        fail('E-mail ou mot de passe incorrect.', 401);
    }
    if ($row['status'] !== 'active') {
        fail('Ce compte est désactivé. Contactez votre manager.', 403);
    }

    $token = create_session((int) $row['id']);
    query('UPDATE users SET last_login_at = NOW() WHERE id = ?', [$row['id']]);
    $user = fetch_one('SELECT ' . USER_COLUMNS . ' FROM users u JOIN roles r ON r.id = u.role_id WHERE u.id = ?', [$row['id']]);
    json_response(['token' => $token, 'user' => $user]);
}

function auth_logout(): void
{
    current_user();
    query('DELETE FROM user_sessions WHERE token_hash = ?', [hash('sha256', bearer_token())]);
    json_response(['message' => 'Déconnexion effectuée.']);
}

function auth_me(): void
{
    json_response(['user' => current_user()]);
}

function auth_change_password(): void
{
    $user = current_user();
    $v = new Validator(request_body());
    $current = $v->string('current_password', 'Le mot de passe actuel', 255);
    $new = $v->password('new_password', 'Le nouveau mot de passe');
    $v->check();

    $hash = fetch_value('SELECT password_hash FROM users WHERE id = ?', [$user['id']]);
    if (!password_verify($current, $hash)) {
        fail('Le mot de passe actuel est incorrect.', 422, ['current_password' => 'Mot de passe incorrect.']);
    }
    query('UPDATE users SET password_hash = ? WHERE id = ?', [password_hash($new, PASSWORD_BCRYPT), $user['id']]);
    // Les autres sessions ouvertes sont fermées par sécurité.
    query('DELETE FROM user_sessions WHERE user_id = ? AND token_hash <> ?', [$user['id'], hash('sha256', bearer_token())]);
    log_activity($user['id'], 'password_changed', 'Mot de passe modifié');
    json_response(['message' => 'Mot de passe modifié.']);
}
