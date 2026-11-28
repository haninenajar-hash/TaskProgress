<?php
// Modèle de configuration de l'API TaskProgress.
// Copier ce fichier en config.php (non versionné) puis renseigner les valeurs.
return [
    'db_host' => '127.0.0.1',
    'db_port' => 3306,
    'db_name' => 'taskprogress',
    'db_user' => 'taskprogress_app',
    'db_pass' => 'change_me_local',          // mot de passe défini dans database/01_create_database.sql
    'upload_dir' => __DIR__ . '/storage/uploads',
    'max_upload_bytes' => 10 * 1024 * 1024,  // 10 Mo par livrable
    'session_days' => 7,                     // durée de validité d'un jeton de connexion
];
