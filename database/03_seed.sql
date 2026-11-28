-- =====================================================================
-- TaskProgress - 03 : données de démonstration (TESTS UNIQUEMENT)
--   mysql -u root taskprogress < database/03_seed.sql
--
-- Tous les comptes de démonstration ont le mot de passe : Demo2026!
-- (empreinte bcrypt ci-dessous). Ne jamais utiliser ces comptes en production.
-- Les dates sont relatives au jour d'exécution (CURDATE()), afin d'avoir
-- toujours des tâches en cours, proches de l'échéance et en retard.
-- Les fichiers des livrables se trouvent dans database/demo_files/ et doivent
-- être copiés dans backend/storage/uploads/ (voir docs/installation.md).
-- =====================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE activity_history;
TRUNCATE TABLE notifications;
TRUNCATE TABLE deliverable_reviews;
TRUNCATE TABLE deliverables;
TRUNCATE TABLE task_comments;
TRUNCATE TABLE tasks;
TRUNCATE TABLE project_members;
TRUNCATE TABLE projects;
TRUNCATE TABLE user_sessions;
TRUNCATE TABLE users;
TRUNCATE TABLE roles;
SET FOREIGN_KEY_CHECKS = 1;

SET @pwd = '$2y$10$FKmp6OebYfIf1OGHn.MKV.x/QyrR3VMCxV/mw4sqO45BXjxzrTj6O';

-- ---------------------------------------------------------------- Rôles
INSERT INTO roles (id, code, label, description) VALUES
(1, 'manager',  'Manager',  'Crée et pilote les projets, attribue les tâches, valide les livrables et gère les comptes.'),
(2, 'employee', 'Employé',  'Consulte ses projets et ses tâches, met à jour son avancement et dépose ses livrables.');

-- ---------------------------------------------------------- Utilisateurs
INSERT INTO users (id, first_name, last_name, email, password_hash, job_title, department, role_id, status, created_at) VALUES
(1, 'Sami',    'Ben Ali',   'sami.benali@taskprogress.test',   @pwd, 'Chef de projet',        'Direction des projets', 1, 'active',   DATE_SUB(NOW(), INTERVAL 120 DAY)),
(2, 'Leila',   'Mansouri',  'leila.mansouri@taskprogress.test', @pwd, 'Responsable finance SI', 'Finance',              1, 'active',   DATE_SUB(NOW(), INTERVAL 110 DAY)),
(3, 'Yassine', 'Trabelsi',  'yassine.trabelsi@taskprogress.test', @pwd, 'Développeur mobile',  'Informatique',          2, 'active',   DATE_SUB(NOW(), INTERVAL 100 DAY)),
(4, 'Amira',   'Gharbi',    'amira.gharbi@taskprogress.test',  @pwd, 'Designer UX/UI',        'Produit',               2, 'active',   DATE_SUB(NOW(), INTERVAL 95 DAY)),
(5, 'Karim',   'Haddad',    'karim.haddad@taskprogress.test',  @pwd, 'Développeur backend',   'Informatique',          2, 'active',   DATE_SUB(NOW(), INTERVAL 90 DAY)),
(6, 'Nour',    'Jebali',    'nour.jebali@taskprogress.test',   @pwd, 'Analyste qualité',      'Qualité',               2, 'active',   DATE_SUB(NOW(), INTERVAL 80 DAY)),
(7, 'Mehdi',   'Saidi',     'mehdi.saidi@taskprogress.test',   @pwd, 'Technicien support',    'Support',               2, 'inactive', DATE_SUB(NOW(), INTERVAL 200 DAY));

-- -------------------------------------------------------------- Projets
INSERT INTO projects (id, name, description, start_date, end_date, manager_id, status) VALUES
(1, 'Refonte du portail client',
    'Nouvelle version du portail client : authentification unifiée, tableau de bord et formulaires simplifiés.',
    DATE_SUB(CURDATE(), INTERVAL 30 DAY), DATE_ADD(CURDATE(), INTERVAL 45 DAY), 1, 'active'),
(2, 'Application de suivi logistique',
    'Application interne de suivi des expéditions avec géolocalisation des livraisons.',
    DATE_SUB(CURDATE(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 60 DAY), 1, 'active'),
(3, 'Migration ERP comptable',
    'Migration des écritures comptables vers le nouvel ERP et contrôle de cohérence.',
    DATE_SUB(CURDATE(), INTERVAL 20 DAY), DATE_ADD(CURDATE(), INTERVAL 70 DAY), 2, 'active'),
(4, 'Audit sécurité 2026',
    'Audit annuel de sécurité des applications internes.',
    DATE_SUB(CURDATE(), INTERVAL 90 DAY), DATE_SUB(CURDATE(), INTERVAL 15 DAY), 1, 'archived');

INSERT INTO project_members (project_id, user_id) VALUES
(1, 3), (1, 4), (1, 5),
(2, 3), (2, 5), (2, 6),
(3, 5), (3, 6),
(4, 6);

-- --------------------------------------------------------------- Tâches
INSERT INTO tasks (id, project_id, assignee_id, created_by, title, description, priority, status, progress,
                   expected_deliverables, created_at, start_date, due_date, completed_at) VALUES
(1, 1, 4, 1, 'Maquettes des écrans principaux',
    'Concevoir les maquettes haute fidélité de l''accueil, du tableau de bord et du profil.',
    'high', 'done', 100, 'Maquettes au format PDF',
    DATE_SUB(NOW(), INTERVAL 28 DAY), DATE_SUB(CURDATE(), INTERVAL 28 DAY), DATE_SUB(CURDATE(), INTERVAL 14 DAY), DATE_SUB(NOW(), INTERVAL 15 DAY)),
(2, 1, 5, 1, 'API d''authentification',
    'Mettre en place la connexion unifiée (jeton, expiration, révocation).',
    'critical', 'in_progress', 60, 'Code source + documentation des endpoints',
    DATE_SUB(NOW(), INTERVAL 20 DAY), DATE_SUB(CURDATE(), INTERVAL 18 DAY), DATE_ADD(CURDATE(), INTERVAL 5 DAY), NULL),
(3, 1, 3, 1, 'Intégration du tableau de bord',
    'Intégrer les indicateurs du tableau de bord à partir des maquettes validées.',
    'medium', 'todo', 0, 'Captures d''écran de l''intégration',
    DATE_SUB(NOW(), INTERVAL 10 DAY), DATE_ADD(CURDATE(), INTERVAL 1 DAY), DATE_ADD(CURDATE(), INTERVAL 12 DAY), NULL),
(4, 1, 4, 1, 'Guide de style',
    'Rédiger le guide de style : couleurs, typographie, composants et règles d''espacement.',
    'medium', 'pending_review', 90, 'Guide de style au format PDF',
    DATE_SUB(NOW(), INTERVAL 12 DAY), DATE_SUB(CURDATE(), INTERVAL 12 DAY), DATE_ADD(CURDATE(), INTERVAL 1 DAY), NULL),
(5, 1, 3, 1, 'Correction des formulaires',
    'Corriger la validation des formulaires d''inscription et de contact.',
    'high', 'to_fix', 70, 'Rapport de correction (PDF)',
    DATE_SUB(NOW(), INTERVAL 15 DAY), DATE_SUB(CURDATE(), INTERVAL 14 DAY), DATE_SUB(CURDATE(), INTERVAL 2 DAY), NULL),
(6, 2, 6, 1, 'Spécifications fonctionnelles',
    'Rédiger les spécifications fonctionnelles du suivi des expéditions.',
    'high', 'done', 100, 'Document de spécifications',
    DATE_SUB(NOW(), INTERVAL 9 DAY), DATE_SUB(CURDATE(), INTERVAL 9 DAY), DATE_SUB(CURDATE(), INTERVAL 3 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY)),
(7, 2, 3, 1, 'Module de géolocalisation',
    'Afficher la position des livreurs et l''historique des trajets.',
    'critical', 'in_progress', 30, 'Démonstration vidéo ou captures',
    DATE_SUB(NOW(), INTERVAL 8 DAY), DATE_SUB(CURDATE(), INTERVAL 7 DAY), DATE_SUB(CURDATE(), INTERVAL 1 DAY), NULL),
(8, 2, 5, 1, 'Base de données des expéditions',
    'Modéliser et créer les tables des expéditions, colis et statuts.',
    'high', 'in_progress', 45, 'Script SQL + schéma',
    DATE_SUB(NOW(), INTERVAL 7 DAY), DATE_SUB(CURDATE(), INTERVAL 6 DAY), DATE_ADD(CURDATE(), INTERVAL 8 DAY), NULL),
(9, 2, 6, 1, 'Plan de tests',
    'Définir les cas de tests fonctionnels et les critères d''acceptation.',
    'low', 'todo', 0, 'Plan de tests (XLSX)',
    DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_ADD(CURDATE(), INTERVAL 3 DAY), DATE_ADD(CURDATE(), INTERVAL 20 DAY), NULL),
(10, 3, 5, 2, 'Inventaire des écritures',
    'Extraire et contrôler les écritures de l''exercice en cours.',
    'medium', 'in_progress', 50, 'Fichier de contrôle (XLSX)',
    DATE_SUB(NOW(), INTERVAL 18 DAY), DATE_SUB(CURDATE(), INTERVAL 18 DAY), DATE_ADD(CURDATE(), INTERVAL 10 DAY), NULL),
(11, 3, 6, 2, 'Script de migration',
    'Écrire et tester le script de reprise des données comptables.',
    'high', 'todo', 0, 'Script + rapport de test',
    DATE_SUB(NOW(), INTERVAL 15 DAY), DATE_SUB(CURDATE(), INTERVAL 5 DAY), DATE_ADD(CURDATE(), INTERVAL 25 DAY), NULL),
(12, 4, 6, 1, 'Rapport d''audit',
    'Synthèse des vulnérabilités et plan de remédiation.',
    'high', 'done', 100, 'Rapport PDF',
    DATE_SUB(NOW(), INTERVAL 85 DAY), DATE_SUB(CURDATE(), INTERVAL 85 DAY), DATE_SUB(CURDATE(), INTERVAL 20 DAY), DATE_SUB(NOW(), INTERVAL 21 DAY));

-- --------------------------------------------------------- Commentaires
INSERT INTO task_comments (task_id, author_id, body, created_at) VALUES
(1, 1, 'Maquettes validées, très bon travail sur la hiérarchie de l''information.', DATE_SUB(NOW(), INTERVAL 15 DAY)),
(2, 5, 'Le renouvellement du jeton est en place, reste la révocation.', DATE_SUB(NOW(), INTERVAL 2 DAY)),
(5, 1, 'Les messages d''erreur doivent apparaître sous chaque champ, pas en haut de page.', DATE_SUB(NOW(), INTERVAL 3 DAY)),
(7, 3, 'Intégration de la carte terminée, je traite l''historique des trajets.', DATE_SUB(NOW(), INTERVAL 1 DAY));

-- ------------------------------------------- Livrables et validations
INSERT INTO deliverables (id, task_id, uploaded_by, original_name, stored_name, mime_type, size_bytes, version, status, note, submitted_at) VALUES
(1, 1, 4, 'maquettes_portail_v1.pdf',  'demo-maquettes-v1.pdf',   'application/pdf', 675, 1, 'approved',             'Version finale des maquettes.',                DATE_SUB(NOW(), INTERVAL 16 DAY)),
(2, 4, 4, 'guide_de_style_v1.pdf',     'demo-guide-style-v1.pdf', 'application/pdf', 665, 1, 'submitted',            'Première version complète du guide.',          DATE_SUB(NOW(), INTERVAL 1 DAY)),
(3, 5, 3, 'correction_formulaires.pdf','demo-formulaires-v1.pdf', 'application/pdf', 674, 1, 'correction_requested', 'Rapport des corrections appliquées.',          DATE_SUB(NOW(), INTERVAL 4 DAY)),
(4, 6, 6, 'specifications_v2.pdf',     'demo-specifications.pdf', 'application/pdf', 677, 1, 'approved',             'Spécifications relues avec l''équipe métier.', DATE_SUB(NOW(), INTERVAL 5 DAY));

INSERT INTO deliverable_reviews (deliverable_id, reviewer_id, decision, comment, reviewed_at) VALUES
(1, 1, 'approved',             'Maquettes conformes au besoin.',                                  DATE_SUB(NOW(), INTERVAL 15 DAY)),
(3, 1, 'correction_requested', 'Les messages d''erreur doivent apparaître sous chaque champ.',   DATE_SUB(NOW(), INTERVAL 3 DAY)),
(4, 1, 'approved',             'Spécifications validées.',                                       DATE_SUB(NOW(), INTERVAL 4 DAY));

-- -------------------------------------------------------- Notifications
INSERT INTO notifications (user_id, type, title, message, task_id, project_id, is_read, created_at) VALUES
(3, 'task_assigned',        'Nouvelle tâche',          'Intégration du tableau de bord vous a été attribuée.',                   3, 1, 0, DATE_SUB(NOW(), INTERVAL 10 DAY)),
(3, 'correction_requested', 'Correction demandée',     'Correction demandée sur « Correction des formulaires ».',              5, 1, 0, DATE_SUB(NOW(), INTERVAL 3 DAY)),
(4, 'deliverable_approved', 'Livrable validé',         'Votre livrable pour « Maquettes des écrans principaux » a été validé.', 1, 1, 1, DATE_SUB(NOW(), INTERVAL 15 DAY)),
(1, 'deliverable_submitted','Livrable à valider',      'Amira Gharbi a déposé un livrable pour « Guide de style ».',             4, 1, 0, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(6, 'deliverable_approved', 'Livrable validé',         'Votre livrable pour « Spécifications fonctionnelles » a été validé.',   6, 2, 1, DATE_SUB(NOW(), INTERVAL 4 DAY));

-- ----------------------------------------------- Historique d'activité
INSERT INTO activity_history (actor_id, project_id, task_id, action, old_value, new_value, details, created_at) VALUES
(1, 1, NULL, 'project_created',       NULL, NULL,           'Projet « Refonte du portail client » créé',        DATE_SUB(NOW(), INTERVAL 30 DAY)),
(1, 1, 1,    'task_created',          NULL, NULL,           'Tâche « Maquettes des écrans principaux » créée',  DATE_SUB(NOW(), INTERVAL 28 DAY)),
(4, 1, 1,    'deliverable_submitted', NULL, 'v1',           'Livrable maquettes_portail_v1.pdf déposé',          DATE_SUB(NOW(), INTERVAL 16 DAY)),
(1, 1, 1,    'deliverable_reviewed',  'submitted', 'approved', 'Livrable validé',                               DATE_SUB(NOW(), INTERVAL 15 DAY)),
(1, 1, 1,    'status_changed',        'pending_review', 'done', 'Tâche terminée après validation',              DATE_SUB(NOW(), INTERVAL 15 DAY)),
(5, 1, 2,    'progress_changed',      '40', '60',           'Avancement mis à jour',                             DATE_SUB(NOW(), INTERVAL 2 DAY)),
(3, 1, 5,    'deliverable_submitted', NULL, 'v1',           'Livrable correction_formulaires.pdf déposé',        DATE_SUB(NOW(), INTERVAL 4 DAY)),
(1, 1, 5,    'deliverable_reviewed',  'submitted', 'correction_requested', 'Correction demandée',               DATE_SUB(NOW(), INTERVAL 3 DAY)),
(4, 1, 4,    'deliverable_submitted', NULL, 'v1',           'Livrable guide_de_style_v1.pdf déposé',             DATE_SUB(NOW(), INTERVAL 1 DAY)),
(3, 2, 7,    'progress_changed',      '10', '30',           'Avancement mis à jour',                             DATE_SUB(NOW(), INTERVAL 1 DAY)),
(1, 2, NULL, 'project_created',       NULL, NULL,           'Projet « Application de suivi logistique » créé',  DATE_SUB(NOW(), INTERVAL 10 DAY)),
(2, 3, NULL, 'project_created',       NULL, NULL,           'Projet « Migration ERP comptable » créé',          DATE_SUB(NOW(), INTERVAL 20 DAY));
