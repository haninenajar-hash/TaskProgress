# TaskProgress — Phase 1 : analyse et conception

Document de cadrage rédigé avant l'implémentation. Il sert de référence pour les choix techniques.

---

## 1. Analyse des ressources pédagogiques

### 1.1 Ressources réellement consultées

| Ressource | Accès | Contenu utile au projet |
|---|---|---|
| Google Classroom (lien fourni) | **Non accessible** : la page exige une connexion Google que je ne peux pas effectuer | — |
| *Syllabus Programmation mobile* (Drive, A. Ayari) | Lu | Progression Android (Kotlin) → Flutter (Dart), séance 12 *SharedPreferences*, séance 13 *API REST (http), JSON – Catalogue connecté*, notifications locales, GitHub à chaque TP |
| *05 – Flutter* (Drive) | Lu | Structure recommandée : `main.dart`, `screens/`, `widgets/`, `services/` ; Stateless/Stateful, `MaterialApp`, `Scaffold`, `Navigator.push/pop`, `TextField` + `TextEditingController`, `SnackBar` |
| *04 – Persistance des données Android* (Drive) | Lu | SharedPreferences (« Remember Me »), JSON (`JSONObject`/`JSONArray`), SQLite (`SQLiteOpenHelper`, `ContentValues`, `rawQuery`) |
| *Fiche module Atelier Client/Serveur* (Drive) | Lu | PHP côté serveur, base relationnelle, **CRUD complet**, **MVC simplifié**, validation et sécurité de base, authentification par session, échanges HTTP/JSON |
| TP2 → TP5 (PDF + projets réalisés dans `MiniShopManager/`) | Analysés et réalisés | voir 1.2 |
| *02 – Composants de base Android*, *03 – ListView & UI/UX*, *TP0+TP1* (Drive) | Repérés, non nécessaires pour les choix ci-dessous | — |

### 1.2 Ce que les TP enseignent

| Thème | Android (TP2, TP3) | Flutter (TP4, TP5) |
|---|---|---|
| Langage | Kotlin, Activities + layouts XML | Dart, widgets |
| Structure | `MainActivity`, `CatalogueActivity`, `DBHelper`, `Produit`, `ProduitAdapter` | `main.dart` + un fichier par écran (`catalogue_page.dart`, `added_products_page.dart`), modèle `product.dart` |
| Nommage | Classes en PascalCase, ids `tvNom`, `btnLogin` | fichiers `snake_case.dart`, classes `PascalCase`, privés `_xxx` |
| Composants | `ListView`, `ArrayAdapter`, `Toast`, `CheckBox`, `EditText` | `Scaffold`, `AppBar`, `ListView.builder`, `ListTile`, `ElevatedButton`, `SnackBar`, `FloatingActionButton` |
| Navigation | `Intent` + `putExtra` | `Navigator.push(MaterialPageRoute)` / `Navigator.pop` |
| Données | SharedPreferences, JSON (`assets`), SQLite local | liste globale en mémoire ; le cours annonce SharedPreferences et `http` + JSON |
| État | — | `StatefulWidget` + `setState` |
| Dépendances | AndroidX standard | aucune (le cours prévoit `http`, `shared_preferences`) |
| Base de données | **SQLite locale** (`SQLiteOpenHelper`) | — ; côté Atelier Client/Serveur : **PHP + base relationnelle** |

**Conséquence** : le cours ne présente pas de connexion directe d'une app mobile à une base SQL distante. Le schéma enseigné est *application → API REST (HTTP/JSON) → serveur → base de données*, ce qui correspond exactement à l'exigence de sécurité du projet.

### 1.3 Environnement constaté sur le PC

| Outil | Version | Statut |
|---|---|---|
| Flutter / Dart | 3.50.1 / 3.14.0 | OK, builds Android validés (TP4/TP5) |
| Android SDK | plateformes 35, 36, 37 ; NDK 28.2 | OK |
| Émulateur | Pixel_7 (API 37) | OK |
| XAMPP — PHP | 7.4.33 (PDO, pdo_mysql, openssl, fileinfo, mbstring) | OK |
| XAMPP — MariaDB | 10.4.27, service Windows `mysql` actif | OK (root local sans mot de passe) |
| Apache (XAMPP) | présent | non requis en développement |
| Node.js | 24.12 | présent, **non utilisé** |
| PostgreSQL (Odoo) | service actif | **non touché** |
| Git / GitHub | compte `haninenajar-hash` connecté | création de dépôt à faire manuellement |
| Réseau | ~50–100 Ko/s | contrainte : limiter les dépendances à télécharger |

---

## 2. Technologie retenue

| Couche | Choix | Justification |
|---|---|---|
| Application mobile | **Flutter (Dart)** | Dernière technologie du cours (TP4/TP5, séances 9–13) ; meilleur contrôle de l'identité visuelle ; mêmes notions (widgets, Navigator, ListView, setState) |
| Backend | **API REST en PHP 7.4 sans framework** (PDO) | PHP est enseigné (Atelier Client/Serveur : CRUD, MVC simplifié, validation, sessions) ; déjà installé ; **aucune dépendance Composer à télécharger** |
| Base de données | **MariaDB 10.4 (MySQL) de XAMPP** | Base relationnelle SQL réelle, déjà installée et active ; administrable avec phpMyAdmin |
| Communication | HTTP + JSON (`package:http`) | Séance 13 du cours (« API REST (http), JSON ») |
| Session mobile | `shared_preferences` (jeton) | Séance 12 du cours, équivalent du « Remember Me » du TP3 |
| Fichiers | `file_picker` (dépôt), téléchargement via l'API + `open_filex` (ouverture) | Indispensables pour les livrables ; aucune alternative sans paquet |

**Écartés** : Node/Express (non enseigné, dépendances npm à télécharger), Firebase (pas SQL), SQLite seul (pas de partage manager/employé), connexion directe Flutter → MySQL (identifiants exposés, interdit), bibliothèques de graphiques et de state management (Provider, Bloc, Riverpod — non enseignés ; `setState` suffit).

### Évolution : application Android native en Kotlin

Après la première version (Flutter), le client mobile a été **réécrit en Kotlin** (dossier `mobile-kotlin/`),
à la demande, pour coller à la partie Android du cours (TP2, TP3). **L'API PHP et la base MariaDB sont
inchangées** : PHP et SQL restent nécessaires côté serveur, car une application mobile ne doit jamais se
connecter directement à la base (les identifiants seraient dans l'APK). La version Flutter est conservée.

| Besoin | Kotlin (`mobile-kotlin/`) | Notion du cours |
|---|---|---|
| Écrans et navigation | une `Activity` + un layout XML par écran, `Intent` / `putExtra`, onglets `BottomNavigationView` | TP2, TP3 |
| Listes | `ListView` + `ArrayAdapter` personnalisés | TP2 |
| Session, « Se souvenir de moi » | `SharedPreferences` (jeton de session, e-mail — jamais le mot de passe) | TP3 |
| Appels à l'API | `HttpURLConnection` dans un thread d'arrière-plan, résultat renvoyé sur le fil principal | Client/Serveur |
| JSON | `org.json` (`JSONObject`, `JSONArray`) | séance JSON |
| Dépôt / ouverture de fichiers | sélecteur système (`OpenDocument`), `FileProvider` + `ACTION_VIEW` | — |

Aucune bibliothèque réseau externe (Retrofit, OkHttp) ni d'architecture avancée (ViewModel, coroutines, Compose)
n'est utilisée, pour rester au niveau des TP.

---

## 3. Architecture proposée

```mermaid
flowchart LR
  subgraph Mobile["Application Flutter (émulateur / téléphone)"]
    UI["screens/ + widgets/"] --> SVC["services/api_service.dart<br/>(http + jeton Bearer)"]
    SVC --> PREF["shared_preferences<br/>(jeton de session)"]
  end
  SVC -- "HTTP JSON<br/>10.0.2.2:8000/api/..." --> API
  subgraph Serveur["Backend PHP (XAMPP)"]
    API["public/index.php<br/>(routeur)"] --> CTRL["controllers/*.php<br/>(règles métier + contrôle des rôles)"]
    CTRL --> LIB["lib/ db.php, auth.php,<br/>validation.php, response.php"]
    CTRL --> FILES["storage/uploads/<br/>(hors dossier public)"]
  end
  LIB -- "PDO, requêtes préparées" --> DB[("MariaDB<br/>taskprogress")]
```

Principes :

- **Toutes les autorisations sont vérifiées côté serveur** : chaque endpoint lit le jeton, charge l'utilisateur et son rôle, puis vérifie le droit (ex. un employé ne peut ni créer de projet, ni lire une tâche qui ne lui est pas attribuée, ni passer une tâche à « Terminée »). Masquer un bouton dans l'app n'est qu'un confort d'affichage.
- **MVC simplifié** (celui de l'Atelier Client/Serveur) : routeur → contrôleurs → fonctions d'accès aux données ; la « vue » est la réponse JSON consommée par Flutter.
- **Mobile** : organisation du cours 05 (`screens/`, `widgets/`, `services/`) + `models/` (comme `product.dart` au TP5) et `theme/`. État local avec `StatefulWidget` + `setState`, pas de framework de gestion d'état.
- **Authentification** : mot de passe haché avec `password_hash()` (bcrypt) ; à la connexion, jeton aléatoire de 256 bits renvoyé une fois, seule son empreinte SHA-256 est stockée (`user_sessions`), expiration 7 jours, révocation à la déconnexion.
- **Fichiers** : extension + type MIME réel (`finfo`) contrôlés (PDF, DOCX, XLSX, PNG, JPG), taille ≤ 10 Mo, nom de stockage aléatoire, dossier non servi directement ; téléchargement uniquement via l'API après contrôle d'accès.
- **Notifications** : enregistrées en base et affichées dans l'app (liste + compteur de non-lues). Les alertes « échéance proche » (≤ 2 jours) et « échéance dépassée » sont générées par le serveur lors de la consultation, sans doublon. Pas de push Firebase (hors périmètre et nécessite un compte).
- **Configuration sensible** : `backend/config.php` (identifiants MySQL) non versionné ; `config.example.php` versionné. Compte MySQL dédié `taskprogress_app` limité à la base `taskprogress`.

---

## 4. Arborescence du projet

```
TaskProgress/
├── README.md
├── .gitignore
├── docs/
│   ├── 01-analyse-conception.md      ← ce document
│   ├── installation.md
│   ├── base-de-donnees.md
│   ├── api.md
│   ├── fonctionnalites.md
│   └── comptes-de-test.md
├── database/
│   ├── 01_create_database.sql        # base + utilisateur applicatif
│   ├── 02_schema.sql                 # tables, clés, contraintes
│   ├── 03_seed.sql                   # données de démonstration
│   └── 04_requetes_exemples.sql      # SELECT / INSERT / UPDATE / DELETE / jointures / dashboards
├── backend/
│   ├── config.example.php            # modèle de configuration (versionné)
│   ├── config.php                    # configuration réelle (NON versionnée)
│   ├── public/
│   │   └── index.php                 # point d'entrée + routeur
│   ├── lib/
│   │   ├── db.php                    # connexion PDO
│   │   ├── response.php              # réponses JSON / erreurs
│   │   ├── auth.php                  # jetons, utilisateur courant, contrôle des rôles
│   │   ├── validation.php            # validation des entrées
│   │   └── activity.php              # historique + notifications
│   ├── controllers/
│   │   ├── auth_controller.php
│   │   ├── users_controller.php
│   │   ├── projects_controller.php
│   │   ├── tasks_controller.php
│   │   ├── deliverables_controller.php
│   │   ├── notifications_controller.php
│   │   └── dashboard_controller.php
│   ├── storage/uploads/              # livrables (NON versionné)
│   └── tests/api_test.php            # scénarios de bout en bout contre l'API
└── mobile/                           # projet Flutter « taskprogress »
    ├── pubspec.yaml
    ├── assets/fonts/                 # police embarquée (licence OFL)
    ├── lib/
    │   ├── main.dart
    │   ├── config.dart               # URL de l'API
    │   ├── theme/app_theme.dart      # couleurs, typographie, styles
    │   ├── models/                   # user, project, task, deliverable, comment, notification_item, activity
    │   ├── services/
    │   │   ├── api_service.dart      # appels HTTP, gestion des erreurs
    │   │   └── session_service.dart  # jeton + utilisateur (shared_preferences)
    │   ├── widgets/                  # status_chip, progress_line, stat_row, empty_state, section_header…
    │   └── screens/
    │       ├── splash_screen.dart
    │       ├── login_screen.dart
    │       ├── home_shell.dart       # navigation principale selon le rôle
    │       ├── employee_dashboard_screen.dart
    │       ├── manager_dashboard_screen.dart
    │       ├── projects_screen.dart
    │       ├── project_detail_screen.dart
    │       ├── project_form_screen.dart
    │       ├── tasks_screen.dart
    │       ├── task_detail_screen.dart
    │       ├── task_form_screen.dart
    │       ├── task_update_screen.dart
    │       ├── deliverable_upload_screen.dart
    │       ├── deliverable_review_screen.dart
    │       ├── employees_screen.dart
    │       ├── employee_form_screen.dart
    │       ├── roles_screen.dart
    │       ├── notifications_screen.dart
    │       ├── profile_screen.dart
    │       └── settings_screen.dart
    └── test/                         # tests de widgets et de modèles
```

---

## 5. Schéma de la base de données

```mermaid
erDiagram
  roles ||--o{ users : "attribue"
  users ||--o{ user_sessions : "ouvre"
  users ||--o{ projects : "dirige (manager)"
  projects ||--o{ project_members : "contient"
  users ||--o{ project_members : "participe"
  projects ||--o{ tasks : "regroupe"
  users ||--o{ tasks : "responsable"
  tasks ||--o{ task_comments : "reçoit"
  tasks ||--o{ deliverables : "reçoit"
  deliverables ||--o{ deliverable_reviews : "évalué par"
  users ||--o{ notifications : "reçoit"
  users ||--o{ activity_history : "effectue"

  roles { int id PK; varchar code UK; varchar label; varchar description }
  users { int id PK; varchar first_name; varchar last_name; varchar email UK; varchar password_hash; varchar job_title; varchar department; int role_id FK; enum status; datetime created_at; datetime last_login_at }
  user_sessions { int id PK; int user_id FK; char token_hash UK; datetime created_at; datetime expires_at }
  projects { int id PK; varchar name; text description; date start_date; date end_date; int manager_id FK; enum status; datetime created_at; datetime updated_at }
  project_members { int project_id PK_FK; int user_id PK_FK; datetime added_at }
  tasks { int id PK; int project_id FK; int assignee_id FK; int created_by FK; varchar title; text description; enum priority; enum status; tinyint progress; text expected_deliverables; datetime created_at; date start_date; date due_date; datetime completed_at; datetime updated_at }
  task_comments { int id PK; int task_id FK; int author_id FK; text body; datetime created_at }
  deliverables { int id PK; int task_id FK; int uploaded_by FK; varchar original_name; varchar stored_name UK; varchar mime_type; int size_bytes; int version; enum status; text note; datetime submitted_at }
  deliverable_reviews { int id PK; int deliverable_id FK; int reviewer_id FK; enum decision; text comment; datetime reviewed_at }
  notifications { int id PK; int user_id FK; varchar type; varchar title; varchar message; int task_id FK; int project_id FK; bool is_read; datetime created_at }
  activity_history { int id PK; int actor_id FK; int project_id FK; int task_id FK; varchar action; varchar old_value; varchar new_value; varchar details; datetime created_at }
```

Règles d'intégrité principales :

| Relation | ON DELETE | Raison |
|---|---|---|
| `users.role_id → roles` | RESTRICT | un rôle utilisé ne peut pas être supprimé |
| `projects.manager_id → users` | RESTRICT | un projet garde toujours son responsable |
| `project_members → projects / users` | CASCADE | l'affectation disparaît avec le projet ou le compte |
| `tasks.project_id → projects` | CASCADE | une tâche n'existe pas sans projet |
| `tasks.assignee_id → users` | SET NULL | la tâche reste, à réaffecter |
| `task_comments`, `deliverables` → `tasks` | CASCADE | dépendent de la tâche |
| `deliverable_reviews → deliverables` | CASCADE | dépendent du livrable |
| `notifications.user_id → users` | CASCADE | données personnelles |
| `activity_history.*` | SET NULL | l'historique est conservé même si l'élément est supprimé |

Contraintes : `email` unique, `stored_name` unique, `token_hash` unique, clé primaire composée `(project_id, user_id)`, `CHECK (progress BETWEEN 0 AND 100)`, `CHECK (end_date >= start_date)`, `CHECK (due_date >= start_date)`. En pratique, les comptes sont désactivés (`status = 'inactive'`) plutôt que supprimés.

### Règles métier implémentées côté serveur

1. Statuts : `todo` (À faire), `in_progress` (En cours), `pending_review` (En attente de validation), `to_fix` (À corriger), `done` (Terminée).
2. Un employé peut passer une tâche à `todo` / `in_progress` et modifier l'avancement (0–99 %) ; **il ne peut jamais la passer à `done`**.
3. Le dépôt d'un livrable passe la tâche à `pending_review`.
4. Validation d'un livrable par le manager → tâche `done`, avancement 100 %, `completed_at` renseigné. Correction demandée → tâche `to_fix`. Refus → tâche `to_fix` avec le motif.
5. Une tâche ne peut être attribuée qu'à un employé membre du projet ; l'échéance doit être postérieure ou égale à la date de début.
6. Un projet archivé est en lecture seule.
7. Une tâche est **en retard** si `due_date < aujourd'hui` et `status <> 'done'`.
8. Chaque changement important écrit une ligne dans `activity_history` et, si nécessaire, une notification au destinataire concerné.

---

## 6. Plan de développement

| Étape | Contenu | Vérification | Commit |
|---|---|---|---|
| 1 | Initialisation : dépôt, `.gitignore`, arborescence, documentation de départ | structure créée | *Initialisation du projet* |
| 2 | Scripts SQL (base, utilisateur applicatif, schéma, données de démonstration, requêtes) | exécution sur MariaDB, contrôle des contraintes | *Base de données SQL* |
| 3 | Socle backend : routeur, PDO, réponses JSON, validation | requêtes HTTP de test | *Architecture backend* |
| 4 | Authentification + rôles (connexion, jeton, déconnexion, profil) | tests : bon/mauvais mot de passe, accès refusé | *Authentification* |
| 5 | API métier : utilisateurs, projets, membres, tâches, commentaires, livrables, validations, notifications, historique, dashboards | `tests/api_test.php` : CRUD + 5 scénarios + autorisations | *Fonctionnalités métier* |
| 6 | Projet Flutter : thème, modèles, services, splash, login, navigation par rôle | `flutter analyze`, tests | *Architecture mobile et interfaces* |
| 7 | Écrans manager et employé (projets, tâches, mise à jour, livrables, validation, employés, rôles, notifications, profil, paramètres) | tests de widgets, émulateur | *Interfaces métier* |
| 8 | Dashboards (indicateurs et graphiques simples calculés en SQL) | comparaison avec requêtes SQL directes | *Dashboards* |
| 9 | Tests de bout en bout sur l'émulateur (scénarios 1 à 5), corrections | captures d'écran | *Tests et corrections* |
| 10 | Documentation finale (README, installation, base, API, comptes de test) | relecture, installation depuis zéro | *Documentation finale* |

### Décisions qui restent à confirmer

1. Validation de la pile **Flutter + API PHP + MariaDB (XAMPP)**.
2. Dépôt GitHub : un **nouveau dépôt** (par exemple `TaskProgress`) est nécessaire. Je ne peux pas le créer moi-même ; il faudra le créer vide sur GitHub avant le premier push.
