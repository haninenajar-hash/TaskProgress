-- =====================================================================
-- TaskProgress - 04 : requêtes d'exemple (celles utilisées par l'API)
--   mysql -u root taskprogress < database/04_requetes_exemples.sql
-- Les écritures sont exécutées dans une transaction annulée à la fin
-- (ROLLBACK) : le script ne modifie pas les données de démonstration.
-- =====================================================================

SET NAMES utf8mb4;

-- ============================ SELECT ================================

-- Connexion : utilisateur actif par e-mail, avec son rôle
SELECT u.id, u.first_name, u.last_name, u.email, r.code AS role, u.status
FROM users u
JOIN roles r ON r.id = u.role_id
WHERE u.email = 'sami.benali@taskprogress.test' AND u.status = 'active';

-- Projets d'un employé (id 3) avec le nombre de ses tâches dans chaque projet
SELECT p.id, p.name, p.status, p.end_date,
       (SELECT COUNT(*) FROM tasks t WHERE t.project_id = p.id AND t.assignee_id = 3) AS my_tasks
FROM projects p
JOIN project_members pm ON pm.project_id = p.id
WHERE pm.user_id = 3
ORDER BY p.end_date;

-- Tâches attribuées à un employé, triées par échéance, avec le retard calculé
SELECT t.id, t.title, p.name AS project, t.priority, t.status, t.progress, t.due_date,
       (t.due_date < CURDATE() AND t.status <> 'done') AS is_overdue
FROM tasks t
JOIN projects p ON p.id = t.project_id
WHERE t.assignee_id = 3
ORDER BY t.due_date;

-- ============================ JOINTURES =============================

-- Détail d'une tâche : projet, responsable, auteur
SELECT t.id, t.title, p.name AS project,
       CONCAT(a.first_name, ' ', a.last_name) AS assignee,
       CONCAT(c.first_name, ' ', c.last_name) AS created_by
FROM tasks t
JOIN projects p   ON p.id = t.project_id
LEFT JOIN users a ON a.id = t.assignee_id
LEFT JOIN users c ON c.id = t.created_by
WHERE t.id = 5;

-- Livrables avec leur dernière décision (jointure sur la revue la plus récente)
SELECT d.id, d.original_name, d.status, t.title AS task,
       CONCAT(u.first_name, ' ', u.last_name) AS uploaded_by,
       r.decision, r.comment
FROM deliverables d
JOIN tasks t ON t.id = d.task_id
JOIN users u ON u.id = d.uploaded_by
LEFT JOIN deliverable_reviews r ON r.id = (
  SELECT MAX(r2.id) FROM deliverable_reviews r2 WHERE r2.deliverable_id = d.id
)
ORDER BY d.submitted_at DESC;

-- Membres d'un projet avec leur nombre de tâches ouvertes
SELECT u.id, CONCAT(u.first_name, ' ', u.last_name) AS member, u.job_title,
       COUNT(t.id) AS open_tasks
FROM project_members pm
JOIN users u ON u.id = pm.user_id
LEFT JOIN tasks t ON t.assignee_id = u.id AND t.project_id = pm.project_id AND t.status <> 'done'
WHERE pm.project_id = 1
GROUP BY u.id, u.first_name, u.last_name, u.job_title;

-- ======================= REQUÊTES DES DASHBOARDS ====================

-- Dashboard employé (id 3) : compteurs
SELECT COUNT(*)                                                   AS assigned,
       SUM(t.status = 'done')                                     AS done,
       SUM(t.status IN ('in_progress', 'to_fix'))                 AS in_progress,
       SUM(t.status = 'pending_review')                           AS pending_review,
       SUM(t.due_date < CURDATE() AND t.status <> 'done')         AS overdue,
       ROUND(COALESCE(AVG(t.progress), 0))                        AS progress_rate
FROM tasks t
JOIN projects p ON p.id = t.project_id
WHERE t.assignee_id = 3 AND p.status <> 'archived';

-- Dashboard manager (id 1) : compteurs globaux sur ses projets non archivés
SELECT (SELECT COUNT(*) FROM projects WHERE manager_id = 1 AND status = 'active') AS active_projects,
       COUNT(t.id)                                                 AS total_tasks,
       SUM(t.status = 'done')                                      AS done,
       SUM(t.status IN ('in_progress', 'to_fix'))                  AS in_progress,
       SUM(t.due_date < CURDATE() AND t.status <> 'done')          AS overdue,
       ROUND(COALESCE(AVG(t.progress), 0))                         AS global_progress
FROM tasks t
JOIN projects p ON p.id = t.project_id
WHERE p.manager_id = 1 AND p.status <> 'archived';

-- Répartition des tâches par statut
SELECT t.status, COUNT(*) AS total
FROM tasks t
JOIN projects p ON p.id = t.project_id
WHERE p.manager_id = 1 AND p.status <> 'archived'
GROUP BY t.status;

-- Avancement par projet
SELECT p.id, p.name, COUNT(t.id) AS tasks, ROUND(COALESCE(AVG(t.progress), 0)) AS progress,
       SUM(t.due_date < CURDATE() AND t.status <> 'done') AS overdue
FROM projects p
LEFT JOIN tasks t ON t.project_id = p.id
WHERE p.manager_id = 1 AND p.status <> 'archived'
GROUP BY p.id, p.name
ORDER BY p.end_date;

-- Charge de travail par employé (tâches ouvertes et en retard)
SELECT u.id, CONCAT(u.first_name, ' ', u.last_name) AS employee,
       SUM(t.status <> 'done')                               AS open_tasks,
       SUM(t.due_date < CURDATE() AND t.status <> 'done')    AS overdue
FROM users u
JOIN tasks t    ON t.assignee_id = u.id
JOIN projects p ON p.id = t.project_id
WHERE p.manager_id = 1 AND p.status <> 'archived'
GROUP BY u.id, u.first_name, u.last_name
ORDER BY open_tasks DESC;

-- Livrables en attente de validation pour le manager
SELECT d.id, d.original_name, t.title, d.submitted_at
FROM deliverables d
JOIN tasks t    ON t.id = d.task_id
JOIN projects p ON p.id = t.project_id
WHERE p.manager_id = 1 AND d.status = 'submitted';

-- ================= INSERT / UPDATE / DELETE (annulés) ===============
START TRANSACTION;

-- Créer un projet et y ajouter un employé
INSERT INTO projects (name, description, start_date, end_date, manager_id, status)
VALUES ('Projet de test SQL', 'Projet créé par le script 04', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), 1, 'active');
SET @p = LAST_INSERT_ID();
INSERT INTO project_members (project_id, user_id) VALUES (@p, 3);

-- Créer une tâche attribuée à cet employé
INSERT INTO tasks (project_id, assignee_id, created_by, title, description, priority, expected_deliverables, start_date, due_date)
VALUES (@p, 3, 1, 'Tâche de test', 'Créée par le script 04', 'high', 'Rapport PDF', CURDATE(), DATE_ADD(CURDATE(), INTERVAL 7 DAY));
SET @t = LAST_INSERT_ID();

-- Mettre à jour l'avancement et le statut
UPDATE tasks SET status = 'in_progress', progress = 40 WHERE id = @t;
INSERT INTO activity_history (actor_id, project_id, task_id, action, old_value, new_value, details)
VALUES (3, @p, @t, 'progress_changed', '0', '40', 'Avancement mis à jour');

SELECT id, title, status, progress FROM tasks WHERE id = @t;

-- Supprimer la tâche puis le projet (les membres sont supprimés en cascade)
DELETE FROM tasks WHERE id = @t;
DELETE FROM projects WHERE id = @p;
SELECT COUNT(*) AS members_restants FROM project_members WHERE project_id = @p;

ROLLBACK;
