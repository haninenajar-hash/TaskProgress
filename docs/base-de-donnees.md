# Base de données

SGBD : **MariaDB 10.4 / MySQL** (XAMPP), moteur InnoDB, encodage `utf8mb4`.
Scripts : `database/01_create_database.sql` → `02_schema.sql` → `03_seed.sql` ; requêtes d'exemple dans `04_requetes_exemples.sql`.

## Modèle relationnel

```mermaid
erDiagram
  roles ||--o{ users : "attribue"
  users ||--o{ user_sessions : "ouvre"
  users ||--o{ projects : "dirige"
  projects ||--o{ project_members : "contient"
  users ||--o{ project_members : "participe"
  projects ||--o{ tasks : "regroupe"
  users ||--o{ tasks : "responsable"
  tasks ||--o{ task_comments : "reçoit"
  tasks ||--o{ deliverables : "reçoit"
  deliverables ||--o{ deliverable_reviews : "évalué par"
  users ||--o{ notifications : "reçoit"
  users ||--o{ activity_history : "effectue"
```

## Tables

| Table | Rôle | Colonnes clés |
|---|---|---|
| `roles` | Rôles (`manager`, `employee`) | `code` unique |
| `users` | Comptes : nom, prénom, e-mail, mot de passe haché, fonction, département, rôle, statut, dates | `email` unique, `role_id` → roles |
| `user_sessions` | Jetons de connexion (empreinte SHA-256, expiration) | `token_hash` unique |
| `projects` | Nom, description, dates, manager responsable, statut | `manager_id` → users |
| `project_members` | Employés participant à un projet (plusieurs-à-plusieurs) | clé primaire `(project_id, user_id)` |
| `tasks` | Titre, description, projet, responsable, priorité, statut, avancement, livrables attendus, dates | `project_id`, `assignee_id`, `created_by` |
| `task_comments` | Commentaires des tâches | `task_id`, `author_id` |
| `deliverables` | Fichiers déposés : nom d'origine, nom de stockage aléatoire, type, taille, version, statut, note | `stored_name` unique |
| `deliverable_reviews` | Chaque décision du manager (validation, refus, correction) | `deliverable_id`, `reviewer_id` |
| `notifications` | Notifications par utilisateur (type, titre, message, lien, lu/non lu) | `user_id`, `task_id`, `project_id` |
| `activity_history` | Traçabilité : action, ancienne/nouvelle valeur, auteur, projet, tâche | `actor_id`, `project_id`, `task_id` |

## Contraintes d'intégrité

| Contrainte | Effet |
|---|---|
| `CHECK (progress BETWEEN 0 AND 100)` | avancement toujours valide |
| `CHECK (due_date >= start_date)`, `CHECK (end_date >= start_date)` | dates cohérentes |
| `ENUM` sur les statuts, priorités, décisions | aucune valeur inconnue |
| Uniques : `email`, `token_hash`, `stored_name`, `(project_id, user_id)` | pas de doublon |
| `users.role_id`, `projects.manager_id` : `ON DELETE RESTRICT` | impossible de supprimer un rôle ou un manager utilisé |
| `project_members`, `tasks.project_id`, `task_comments`, `deliverables`, `deliverable_reviews`, `notifications.user_id` : `ON DELETE CASCADE` | les données dépendantes disparaissent avec leur parent |
| `tasks.assignee_id`, `activity_history.*`, `notifications.task_id` : `ON DELETE SET NULL` | la tâche et l'historique sont conservés |

Ces contraintes ont été vérifiées : progression à 150 %, dates inversées, e-mail en double, rôle inexistant,
suppression d'un rôle ou d'un manager utilisé, membre en double et statut inconnu sont tous **refusés par la base**.

## Statuts

| Tâche (`tasks.status`) | Libellé | Qui le positionne |
|---|---|---|
| `todo` | À faire | création, employé, manager |
| `in_progress` | En cours | employé, manager |
| `pending_review` | En attente de validation | automatique au dépôt d'un livrable |
| `to_fix` | À corriger | automatique (correction demandée ou refus) |
| `done` | Terminée | automatique à la validation du livrable, ou manager |

Une tâche en retard = `due_date < CURDATE()` et `status <> 'done'` (calculé, non stocké).

## Requêtes des dashboards

Les indicateurs sont calculés en SQL à chaque consultation (voir `04_requetes_exemples.sql` et
`backend/controllers/dashboard_controller.php`) : compteurs par statut, retards, moyenne d'avancement,
avancement par projet (`GROUP BY project`), charge par employé (`GROUP BY assignee`), livrables en attente.
Le test `backend/tests/api_test.php` compare les chiffres de l'API avec des requêtes SQL directes.

## Sécurité des accès

- L'API utilise un compte MySQL dédié (`taskprogress_app`) limité aux opérations `SELECT, INSERT, UPDATE, DELETE`
  sur la seule base `taskprogress` (il ne peut ni créer ni supprimer de base ou de table).
- Toutes les requêtes passent par des **requêtes préparées PDO** (`ATTR_EMULATE_PREPARES = false`) :
  aucune donnée utilisateur n'est concaténée dans le SQL.
