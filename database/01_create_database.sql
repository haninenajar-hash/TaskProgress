-- =====================================================================
-- TaskProgress - 01 : création de la base et de l'utilisateur applicatif
-- SGBD : MariaDB 10.4+ / MySQL 8+ (XAMPP)
-- À exécuter avec un compte administrateur (ex. root) :
--   mysql -u root < database/01_create_database.sql
-- =====================================================================

CREATE DATABASE IF NOT EXISTS taskprogress
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

-- Compte utilisé par l'API PHP : il n'a accès qu'à la base taskprogress.
-- IMPORTANT : remplacez 'change_me_local' par un mot de passe fort,
-- puis reportez-le dans backend/config.php (fichier non versionné).
CREATE USER IF NOT EXISTS 'taskprogress_app'@'localhost' IDENTIFIED BY 'change_me_local';

GRANT SELECT, INSERT, UPDATE, DELETE ON taskprogress.* TO 'taskprogress_app'@'localhost';

FLUSH PRIVILEGES;
