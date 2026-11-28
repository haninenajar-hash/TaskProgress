# TaskProgress

Application mobile de **gestion de projets et de suivi des tâches** pour les entreprises : les managers
créent les projets, attribuent les tâches, suivent l'avancement et valident les livrables ; les employés
consultent leurs missions, mettent à jour leur travail, déposent leurs fichiers et reçoivent les retours.

Projet réalisé dans le cadre du module **Programmation mobile** (L3 GTIC, ISET'COM), en cohérence avec
les notions du cours : Flutter (widgets, `Navigator`, `ListView`, `setState`), `shared_preferences`,
API REST `http` + JSON, et côté serveur PHP + base relationnelle (Atelier Client/Serveur).

## Architecture

```
Application Flutter ──HTTP/JSON (jeton Bearer)──▶ API REST PHP ──PDO (requêtes préparées)──▶ MariaDB/MySQL
   mobile/                                          backend/                                    database/
```

| Couche | Technologie | Dossier |
|---|---|---|
| Application mobile | Flutter 3.50 / Dart 3.14 | `mobile/` |
| API REST | PHP 7.4 sans framework (routeur, contrôleurs, PDO) | `backend/` |
| Base de données | MariaDB 10.4 / MySQL (XAMPP) | `database/` |

L'application ne se connecte **jamais** directement à la base : elle passe par l'API, qui vérifie
l'authentification et les autorisations de chaque requête. Voir [docs/01-analyse-conception.md](docs/01-analyse-conception.md).

```
TaskProgress/
├── database/      scripts SQL (création, schéma, données de démonstration, requêtes) + fichiers de démo
├── backend/       public/index.php (routeur), lib/ (PDO, auth, validation), controllers/, tests/, storage/
├── mobile/        lib/ : screens/, widgets/, services/, models/, theme/, utils/ ; test/
└── docs/          analyse, installation, base de données, API, fonctionnalités, comptes de test
```

## Démarrage rapide

Prérequis : XAMPP (PHP 7.4+, MariaDB), Flutter 3.50+, Android SDK avec NDK 28.2, un émulateur Android.

```bash
# 1. Base de données (remplacer d'abord 'change_me_local' dans 01_create_database.sql)
mysql -u root < database/01_create_database.sql
mysql -u root taskprogress < database/02_schema.sql
mysql -u root taskprogress < database/03_seed.sql

# 2. API
copy backend\config.example.php backend\config.php      # puis renseigner le mot de passe MySQL
copy database\demo_files\*.pdf backend\storage\uploads\
cd backend && php -S 127.0.0.1:8000 -t public public/index.php

# 3. Application (dans un autre terminal, émulateur démarré)
cd mobile && flutter pub get && flutter run
```

Guide détaillé : [docs/installation.md](docs/installation.md).

## Comptes de démonstration

Mot de passe commun : `Demo2026!` — **réservés aux tests**, détails dans [docs/comptes-de-test.md](docs/comptes-de-test.md).

| Rôle | E-mail |
|---|---|
| Manager | sami.benali@taskprogress.test |
| Employé | yassine.trabelsi@taskprogress.test |
| Employé | amira.gharbi@taskprogress.test |

## Fonctionnalités

- **Deux espaces** (employé / manager) avec des onglets adaptés au rôle ; autorisations contrôlées par le serveur.
- **Projets** : création, modification, membres, archivage (lecture seule), suppression des projets vides.
- **Tâches** : priorité, dates, responsable (membre du projet), livrables attendus, statut, avancement, commentaires, historique.
- **Statuts** : À faire, En cours, En attente de validation, À corriger, Terminée — « Terminée » uniquement après validation du manager.
- **Livrables** : dépôt PDF/DOCX/XLSX/PNG/JPG (10 Mo), versions successives, téléchargement contrôlé, validation / refus / demande de correction commentée.
- **Notifications** : attribution, modification, échéance proche ou dépassée, dépôt, décision, commentaire.
- **Dashboards** calculés en SQL sur les données réelles (aucun chiffre fictif).
- **Gestion des comptes et des rôles**, profil, historique d'activité, paramètres (serveur, mot de passe).

Liste complète des écrans : [docs/fonctionnalites.md](docs/fonctionnalites.md) — API : [docs/api.md](docs/api.md) —
modèle de données : [docs/base-de-donnees.md](docs/base-de-donnees.md).

## Sécurité

- Mots de passe hachés avec bcrypt (`password_hash`), jamais renvoyés par l'API.
- Jetons de session aléatoires (256 bits), seule leur empreinte SHA-256 est stockée ; expiration 7 jours ; révocation à la déconnexion et à la désactivation du compte.
- Requêtes préparées PDO (protection contre l'injection SQL), validation de toutes les entrées côté serveur.
- Compte MySQL applicatif limité à la base `taskprogress` ; identifiants dans `backend/config.php` (non versionné).
- Fichiers : extension et type réel contrôlés, nom de stockage aléatoire, dossier non public, téléchargement après contrôle d'accès.
- HTTP non chiffré autorisé uniquement dans la version *debug* de l'application (API locale de développement).

## Tests

| Commande | Résultat |
|---|---|
| `php backend/tests/api_test.php` | 78 vérifications : 5 scénarios métier de bout en bout, autorisations, CRUD, dashboards comparés à la base |
| `flutter analyze` (dans `mobile/`) | aucun problème |
| `flutter test` (dans `mobile/`) | modèles, mise en forme, écran de connexion, ligne de tâche |

Les scénarios ont également été joués sur l'émulateur Android (captures dans `docs/captures/`).

## Captures (émulateur Android, données réelles de l'API)

| Connexion | Dashboard manager | Dashboard employé | Détail d'une tâche |
|---|---|---|---|
| ![](docs/captures/01_connexion.png) | ![](docs/captures/02_dashboard_manager.png) | ![](docs/captures/06_dashboard_employe.png) | ![](docs/captures/15_tache_a_corriger.png) |

| Dépôt de livrable | Examen du livrable | Notifications | Équipe |
|---|---|---|---|
| ![](docs/captures/10_depot_livrable.png) | ![](docs/captures/12_examen_livrable.png) | ![](docs/captures/13_notifications_employe.png) | ![](docs/captures/18_equipe.png) |

Toutes les captures : [docs/captures/](docs/captures/).

## Dépendances

- **Mobile** : `http`, `shared_preferences`, `file_picker`, `path_provider`, `open_filex`, `flutter_localizations` (SDK) ; police IBM Plex Sans (OFL).
- **Backend** : aucune dépendance externe (extensions PHP `pdo_mysql`, `fileinfo`, `mbstring`, `openssl`).
