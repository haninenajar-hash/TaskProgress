# API REST

Base : `http://<serveur>:8000/api` — JSON en entrée et en sortie (sauf dépôt et téléchargement de fichiers).

## Authentification

1. `POST /auth/login` avec `{"email", "password"}` → `{"token", "user"}`.
2. Envoyer ensuite l'en-tête `Authorization: Bearer <token>` à chaque requête.
3. Le jeton expire après 7 jours ; `POST /auth/logout` le révoque. Seule son empreinte SHA-256 est stockée.

## Format des erreurs

```json
{ "error": "Certaines informations sont invalides.", "errors": { "due_date": "Échéance invalide." } }
```

| Code | Signification |
|---|---|
| 401 | non connecté, jeton invalide ou expiré |
| 403 | action non autorisée pour ce rôle ou cette ressource |
| 404 | ressource introuvable |
| 409 | conflit métier (projet archivé, livrable déjà traité, doublon…) |
| 422 | données invalides (détail par champ dans `errors`) |
| 500 | erreur serveur (détail uniquement dans le journal du serveur) |

## Endpoints

Légende : **M** = manager, **E** = employé, **M/E** = les deux (avec un périmètre différent).

| Méthode | Chemin | Accès | Description |
|---|---|---|---|
| GET | `/health` | public | état de l'API et de la base |
| POST | `/auth/login` | public | connexion |
| POST | `/auth/logout` | M/E | déconnexion |
| GET | `/auth/me` | M/E | utilisateur connecté |
| PUT | `/auth/password` | M/E | changement de mot de passe |
| GET | `/dashboard` | M/E | indicateurs du tableau de bord (selon le rôle) |
| GET | `/activity?limit=50` | M/E | historique (le sien / celui de ses projets) |
| GET | `/users?role=&status=&q=` | M | comptes (avec tâches ouvertes et en retard) |
| POST | `/users` | M | créer un compte |
| GET | `/users/{id}` | M | fiche : projets et charge de travail |
| PUT | `/users/{id}` | M | modifier (rôle, statut, mot de passe…) |
| GET | `/roles` | M | rôles, permissions, nombre de comptes |
| GET | `/projects?status=current\|archived\|all` | M/E | projets dirigés / projets dont on est membre |
| POST | `/projects` | M | créer (avec `member_ids`) |
| GET | `/projects/{id}` | M/E | détail : membres, tâches, activité |
| PUT | `/projects/{id}` | M | modifier |
| DELETE | `/projects/{id}` | M | supprimer (uniquement sans tâche) |
| POST | `/projects/{id}/archive` | M | archiver (lecture seule ensuite) |
| POST | `/projects/{id}/members` | M | ajouter un employé |
| DELETE | `/projects/{id}/members/{userId}` | M | retirer un employé (sans tâche ouverte) |
| GET | `/tasks?project_id=&status=&overdue=1&q=` | M/E | tâches des projets du manager / tâches attribuées |
| POST | `/tasks` | M | créer et attribuer |
| GET | `/tasks/{id}` | M/E | détail : commentaires, livrables, décisions, historique |
| PUT | `/tasks/{id}` | M | modifier (contenu, responsable, dates, statut) |
| DELETE | `/tasks/{id}` | M | supprimer |
| PUT | `/tasks/{id}/progress` | M/E | statut + avancement + commentaire (employé : `todo`/`in_progress` uniquement) |
| POST | `/tasks/{id}/comments` | M/E | ajouter un commentaire |
| POST | `/tasks/{id}/deliverables` | E (responsable) | dépôt multipart (`file`, `note`) |
| GET | `/deliverables?status=submitted\|all` | M/E | livrables à valider (manager) / ses dépôts (employé) |
| GET | `/deliverables/{id}` | M/E | détail et décisions |
| GET | `/deliverables/{id}/download` | M/E | téléchargement contrôlé |
| POST | `/deliverables/{id}/review` | M | `{"decision": approved\|correction_requested\|rejected, "comment"}` |
| GET | `/notifications` | M/E | 100 dernières + nombre de non-lues |
| GET | `/notifications/unread-count` | M/E | nombre de non-lues |
| POST | `/notifications/{id}/read` | M/E | marquer comme lue |
| POST | `/notifications/read-all` | M/E | tout marquer comme lu |

## Règles appliquées par le serveur

- Un manager n'accède qu'aux projets qu'il dirige ; un employé, qu'aux projets dont il est membre et aux tâches qui lui sont attribuées.
- Un employé ne peut pas passer une tâche à « Terminée » ; seule la validation d'un livrable (ou le manager) le fait.
- Le responsable d'une tâche doit être un employé actif **membre du projet**.
- Livrables : PDF, DOCX, XLSX, PNG, JPG ; 10 Mo maximum ; type réel vérifié (`finfo`) ; nom de stockage aléatoire ;
  dossier `storage/uploads` non accessible directement ; un seul livrable en attente par tâche.
- Projet archivé : aucune modification (tâches, membres, livrables).
- Un manager ne peut ni retirer son propre rôle ni désactiver son propre compte ; la désactivation d'un compte ferme ses sessions.
