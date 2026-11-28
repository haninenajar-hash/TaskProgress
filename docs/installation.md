# Installation et configuration

Ce guide permet de lancer TaskProgress sur un poste Windows (testé) ; les commandes sont identiques sur macOS/Linux en adaptant les chemins.

## 1. Prérequis

| Outil | Version testée | Rôle |
|---|---|---|
| XAMPP (PHP + MariaDB) | PHP 7.4.33, MariaDB 10.4.27 | API et base de données |
| Flutter SDK | 3.50.1 (Dart 3.14) | Application mobile |
| Android Studio + Android SDK | SDK 36/37, NDK 28.2.13676358 | Compilation Android, émulateur |
| Git | 2.53 | Versionnement |

Extensions PHP nécessaires (activées par défaut dans XAMPP) : `pdo_mysql`, `fileinfo`, `mbstring`, `openssl`.

> Le NDK 28.2 est exigé par le plugin Android de Flutter 3.50. Il s'installe depuis Android Studio :
> *Settings → Languages & Frameworks → Android SDK → SDK Tools → NDK (Side by side)*.

## 2. Base de données

1. Démarrer **MySQL** depuis le panneau XAMPP (ou le service Windows `mysql`).
2. Ouvrir `database/01_create_database.sql` et remplacer `change_me_local` par un mot de passe fort.
3. Exécuter les scripts dans l'ordre (depuis la racine du projet) :

```bash
C:\xampp\mysql\bin\mysql.exe -u root < database/01_create_database.sql
C:\xampp\mysql\bin\mysql.exe -u root taskprogress < database/02_schema.sql
C:\xampp\mysql\bin\mysql.exe -u root taskprogress < database/03_seed.sql
```

Les scripts peuvent aussi être importés depuis **phpMyAdmin** (onglet *Importer*), dans le même ordre.

4. (Facultatif) Vérifier les requêtes d'exemple — elles ne modifient pas les données :

```bash
C:\xampp\mysql\bin\mysql.exe -u root taskprogress -t < database/04_requetes_exemples.sql
```

## 3. API PHP

1. Copier le modèle de configuration et renseigner le mot de passe choisi à l'étape 2 :

```bash
copy backend\config.example.php backend\config.php
```

`backend/config.php` n'est **pas versionné** (voir `.gitignore`).

2. Copier les fichiers des livrables de démonstration :

```bash
copy database\demo_files\*.pdf backend\storage\uploads\
```

3. Lancer l'API (depuis le dossier `backend`) :

```bash
cd backend
C:\xampp\php\php.exe -S 127.0.0.1:8000 -t public public/index.php
```

4. Vérifier : http://127.0.0.1:8000/api/health doit répondre `{"status":"ok","database":"connected"}`.

> Pour un téléphone réel sur le même réseau Wi-Fi, lancer le serveur avec `-S 0.0.0.0:8000` et saisir
> `http://<adresse IP du PC>:8000/api` dans *Paramètres → Serveur* de l'application.
> En production, l'API doit être servie en **HTTPS** (Apache/Nginx) : la version *release* de l'application
> n'autorise pas le HTTP non chiffré.

## 4. Application mobile

```bash
cd mobile
flutter pub get
flutter run            # émulateur Android démarré
```

L'adresse par défaut de l'API est `http://10.0.2.2:8000/api` : depuis l'émulateur Android, `10.0.2.2`
désigne l'ordinateur hôte. Elle se modifie dans l'écran *Paramètres* (accessible depuis la connexion).

Générer un APK de test : `flutter build apk --debug` (fichier `build/app/outputs/flutter-apk/app-debug.apk`).

## 5. Tests

```bash
# API : 78 vérifications (scénarios métier, autorisations, CRUD, dashboards)
cd backend
C:\xampp\php\php.exe tests/api_test.php

# Application : modèles, mise en forme, widgets
cd mobile
flutter analyze
flutter test
```

Le test de l'API modifie les données : réexécuter `database/03_seed.sql` ensuite pour revenir à l'état de démonstration.

## 6. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| « Impossible de joindre le serveur » | API non lancée ou mauvaise adresse | Lancer `php -S …`, vérifier l'adresse dans *Paramètres* |
| `{"error":"La base de données est indisponible…"}` | MySQL arrêté ou mot de passe incorrect | Démarrer MySQL, vérifier `backend/config.php` |
| « Configuration manquante » | `config.php` absent | Copier `config.example.php` en `config.php` |
| Build Android : NDK introuvable | NDK 28.2 non installé | Installer le NDK (voir prérequis) |
| Livrable de démonstration introuvable (404) | Fichiers non copiés | Copier `database/demo_files/*.pdf` dans `backend/storage/uploads/` |
