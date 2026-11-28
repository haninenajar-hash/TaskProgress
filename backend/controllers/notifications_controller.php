<?php
// Notifications de l'utilisateur connecté.

function notifications_list(): void
{
    $user = current_user();
    check_deadline_notifications($user);
    $items = fetch_all('SELECT id, type, title, message, task_id, project_id, is_read, created_at
                        FROM notifications WHERE user_id = ? ORDER BY created_at DESC, id DESC LIMIT 100', [$user['id']]);
    json_response(['notifications' => $items, 'unread' => unread_count($user['id'])]);
}

function notifications_unread(): void
{
    $user = current_user();
    check_deadline_notifications($user);
    json_response(['unread' => unread_count($user['id'])]);
}

function notifications_mark_read(int $id): void
{
    $user = current_user();
    $stmt = query('UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?', [$id, $user['id']]);
    if ($stmt->rowCount() === 0 && fetch_value('SELECT COUNT(*) FROM notifications WHERE id = ? AND user_id = ?', [$id, $user['id']]) == 0) {
        fail('Notification introuvable.', 404);
    }
    json_response(['unread' => unread_count($user['id'])]);
}

function notifications_mark_all_read(): void
{
    $user = current_user();
    query('UPDATE notifications SET is_read = 1 WHERE user_id = ?', [$user['id']]);
    json_response(['unread' => 0]);
}

function unread_count(int $userId): int
{
    return (int) fetch_value('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0', [$userId]);
}
