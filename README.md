# TaskProgress

Application mobile de **gestion de projets et de suivi des tâches** pour les entreprises : les managers
créent les projets, attribuent les tâches, suivent l'avancement et valident les livrables ; les employés
consultent leurs missions, mettent à jour leur travail, déposent leurs fichiers et reçoivent les retours.

Projet réalisé dans le cadre du module **Programmation mobile** (L3 GTIC, ISET'COM), en cohérence avec
les notions du cours : Android natif en Kotlin (Activities + layouts XML, `Intent`/`putExtra`, `ListView` +
`ArrayAdapter`, `SharedPreferences`, JSON), Flutter, et côté serveur PHP + base relationnelle (Atelier Client/Serveur).

L'application mobile existe en **deux versions qui utilisent la même API et la même base** :

- **`mobile-kotlin/`** — application **Android native en Kotlin** (version principale) ;
- **`mobile/`** — la version **Flutter** d'origine, conservée.

## Architecture

```
Application Kotlin (mobile-kotlin/) ─┐
                                     ├─HTTP/JSON (jeton Bearer)─▶ API REST PHP ─PDO (requêtes préparées)─▶ MariaDB/MySQL
Application Flutter (mobile/) ───────┘                              backend/                               database/
```

| Couche | Technologie | Dossier |
|---|---|---|
| Application mobile (principale) | Kotlin, Android SDK 37 (min. Android 10), Material 3, `HttpURLConnection` + `org.json` | `mobile-kotlin/` |
| Application mobile (Flutter) | Flutter 3.50 / Dart 3.14 | `mobile/` |
| API REST | PHP 7.4 sans framework (routeur, contrôleurs, PDO) | `backend/` |
| Base de données | MariaDB 10.4 / MySQL (XAMPP) | `database/` |

L'application ne se connecte **jamais** directement à la base : elle passe par l'API, qui vérifie
l'authentification et les autorisations de chaque requête. Voir [docs/01-analyse-conception.md](docs/01-analyse-conception.md).

```
TaskProgress/
├── database/      scripts SQL (création, schéma, données de démonstration, requêtes) + fichiers de démo
├── backend/       public/index.php (routeur), lib/ (PDO, auth, validation), controllers/, tests/, storage/
├── mobile-kotlin/ app/src/main : java/…/app (une Activity par écran), data/ (API, session, modèles), ui/ ; res/ (layouts XML)
├── mobile/        version Flutter — lib/ : screens/, widgets/, services/, models/, theme/, utils/ ; test/
└── docs/          analyse, installation, base de données, API, fonctionnalités, comptes de test, captures
```

## Démarrage rapide

Prérequis : XAMPP (PHP 7.4+, MariaDB), Android Studio (SDK 37) avec un émulateur Android
(et Flutter 3.50+ avec le NDK 28.2 uniquement pour la version Flutter).

```bash
# 1. Base de données (remplacer d'abord 'change_me_local' dans 01_create_database.sql)
mysql -u root < database/01_create_database.sql
mysql -u root taskprogress < database/02_schema.sql
mysql -u root taskprogress < database/03_seed.sql

# 2. API
copy backend\config.example.php backend\config.php      # puis renseigner le mot de passe MySQL
copy database\demo_files\*.pdf backend\storage\uploads\
cd backend && php -S 127.0.0.1:8000 -t public public/index.php

# 3. Application Kotlin (émulateur démarré) : ouvrir mobile-kotlin/ dans Android Studio puis Run,
#    ou en ligne de commande :
cd mobile-kotlin && gradlew installDebug

# 3 bis. Version Flutter
cd mobile && flutter pub get && flutter run
```

Au premier lancement sous Android 17, l'application Kotlin demande l'autorisation d'accéder au **réseau local**
(nécessaire pour joindre l'API sur le PC) : répondre *Autoriser*.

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

Présentation « mise en situation professionnelle » : [docs/portfolio-mise-en-situation.md](docs/portfolio-mise-en-situation.md).

Liste complète des écrans : [docs/fonctionnalites.md](docs/fonctionnalites.md) — API : [docs/api.md](docs/api.md) —
modèle de données : [docs/base-de-donnees.md](docs/base-de-donnees.md).

## Sécurité

- Mots de passe hachés avec bcrypt (`password_hash`), jamais renvoyés par l'API.
- Jetons de session aléatoires (256 bits), seule leur empreinte SHA-256 est stockée ; expiration 7 jours ; révocation à la déconnexion et à la désactivation du compte.
- Requêtes préparées PDO (protection contre l'injection SQL), validation de toutes les entrées côté serveur.
- Compte MySQL applicatif limité à la base `taskprogress` ; identifiants dans `backend/config.php` (non versionné).
- Fichiers : extension et type réel contrôlés, nom de stockage aléatoire, dossier non public, téléchargement après contrôle d'accès.
- HTTP non chiffré autorisé uniquement dans la version *debug* des applications (API locale de développement).
- L'application mobile ne contient aucun identifiant de base de données : elle ne connaît que l'adresse de l'API ; le jeton de session est conservé dans les `SharedPreferences` (Kotlin) / `shared_preferences` (Flutter), jamais le mot de passe.

## Tests

| Commande | Résultat |
|---|---|
| `php backend/tests/api_test.php` | 78 vérifications : 5 scénarios métier de bout en bout, autorisations, CRUD, dashboards comparés à la base |
| `gradlew testDebugUnitTest` (dans `mobile-kotlin/`) | tests unitaires Kotlin : dates, échéances, tailles de fichiers, libellés, mot de passe |
| `flutter analyze` / `flutter test` (dans `mobile/`) | version Flutter : aucun problème ; modèles, mise en forme, widgets |

Les 5 scénarios ont aussi été joués **dans l'application Kotlin sur l'émulateur Android** (Android 17),
avec vérification de chaque étape dans MySQL : création projet + tâche par le manager → mise à jour et dépôt
d'un livrable par l'employé → demande de correction → nouvelle version validée (tâche terminée à 100 %) →
dashboards manager et employé identiques aux requêtes SQL. Détail : [docs/installation.md](docs/installation.md#7-tests-de-bout-en-bout-application-kotlin).

## Captures — application Kotlin (émulateur Android, données réelles de l'API)

| Connexion | Dashboard manager | Dashboard employé | Détail d'une tâche |
|---|---|---|---|
| ![](docs/captures-kotlin/01_connexion.png) | ![](docs/captures-kotlin/19_dashboard_manager_apres.png) | ![](docs/captures-kotlin/20_dashboard_employe_apres.png) | ![](docs/captures-kotlin/17_depot_v2.png) |

| Dépôt de livrable | Examen du livrable | Notifications | Équipe |
|---|---|---|---|
| ![](docs/captures-kotlin/10_depot_livrable.png) | ![](docs/captures-kotlin/18_validation_v2.png) | ![](docs/captures-kotlin/16_notifications_employe.png) | ![](docs/captures-kotlin/24_equipe.png) |

Toutes les captures : [docs/captures-kotlin/](docs/captures-kotlin/) (Kotlin) et [docs/captures/](docs/captures/) (Flutter).

## Dépendances

- **Kotlin** : AndroidX (`appcompat`, `core-ktx`, `activity-ktx`, `constraintlayout`) et Material Components ; réseau avec `HttpURLConnection` et JSON avec `org.json` (inclus dans Android) ; police IBM Plex Sans (OFL).
- **Flutter** : `http`, `shared_preferences`, `file_picker`, `path_provider`, `open_filex`, `flutter_localizations` (SDK) ; police IBM Plex Sans (OFL).
- **Backend** : aucune dépendance externe (extensions PHP `pdo_mysql`, `fileinfo`, `mbstring`, `openssl`).
