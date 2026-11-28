<?php
// Accès à la base MySQL/MariaDB avec PDO (requêtes préparées uniquement).

function config(string $key)
{
    static $config = null;
    if ($config === null) {
        $file = __DIR__ . '/../config.php';
        if (!is_file($file)) {
            fail('Configuration manquante : copiez backend/config.example.php en backend/config.php', 500);
        }
        $config = require $file;
    }
    return $config[$key] ?? null;
}

function db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $dsn = sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4',
            config('db_host'), config('db_port'), config('db_name'));
        $pdo = new PDO($dsn, config('db_user'), config('db_pass'), [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,   // vrais paramètres liés : protection contre l'injection SQL
            PDO::ATTR_STRINGIFY_FETCHES => false,  // les entiers restent des entiers dans le JSON
        ]);
    }
    return $pdo;
}

/** Exécute une requête préparée et retourne le PDOStatement. */
function query(string $sql, array $params = []): PDOStatement
{
    $stmt = db()->prepare($sql);
    $stmt->execute($params);
    return $stmt;
}

function fetch_one(string $sql, array $params = []): ?array
{
    $row = query($sql, $params)->fetch();
    return $row === false ? null : $row;
}

function fetch_all(string $sql, array $params = []): array
{
    return query($sql, $params)->fetchAll();
}

function fetch_value(string $sql, array $params = [])
{
    $value = query($sql, $params)->fetchColumn();
    return $value === false ? null : $value;
}

function last_id(): int
{
    return (int) db()->lastInsertId();
}
