# Installation et configuration

Ce guide permet de lancer TaskProgress sur un poste Windows (testé) ; les commandes sont identiques sur macOS/Linux en adaptant les chemins.

## 1. Prérequis

| Outil | Version testée | Rôle |
|---|---|---|
| XAMPP (PHP + MariaDB) | PHP 7.4.33, MariaDB 10.4.27 | API et base de données |
| Android Studio + Android SDK | Android Studio (JDK intégré), SDK 37, émulateur Android 17 | Application Kotlin, émulateur |
| Gradle / plugin Android | Gradle 9.6 (wrapper fourni), AGP 9.4.1 | Compilation de l'application Kotlin |
| Flutter SDK + NDK | Flutter 3.50.1 (Dart 3.14), NDK 28.2.13676358 | Version Flutter uniquement |
| Git | 2.53 | Versionnement |

Extensions PHP nécessaires (activées par défaut dans XAMPP) : `pdo_mysql`, `fileinfo`, `mbstring`, `openssl`.

> Le NDK 28.2 n'est nécessaire que pour la version Flutter (exigé par son plugin Android). Il s'installe depuis Android Studio :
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

## 4. Application mobile Kotlin (version principale)

**Avec Android Studio** : *File → Open* → dossier `mobile-kotlin/`, attendre la synchronisation Gradle,
démarrer un émulateur puis *Run ▶* (configuration `app`).

**En ligne de commande** (PowerShell, depuis `mobile-kotlin/`, émulateur démarré) :

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"   # JDK fourni avec Android Studio
.\gradlew.bat installDebug      # compile et installe app-debug.apk sur l'émulateur
```

L'APK est produit dans `app/build/outputs/apk/debug/app-debug.apk`. Le fichier `local.properties`
(chemin du SDK) est créé par Android Studio et n'est pas versionné.

- L'adresse par défaut de l'API est `http://10.0.2.2:8000/api` : depuis l'émulateur Android, `10.0.2.2`
  désigne l'ordinateur hôte. Elle se modifie dans l'écran *Paramètres* (bouton *Serveur* de la connexion).
- **Android 17** : une application qui cible l'API 37 doit obtenir l'autorisation **« appareils à proximité /
  réseau local »** (`ACCESS_LOCAL_NETWORK`) pour joindre une adresse privée (10.x, 192.168.x, 10.0.2.2…).
  L'application la demande au premier appel réseau : répondre *Autoriser*. En cas de refus, la réactiver dans
  *Paramètres Android → Applications → TaskProgress → Autorisations*.
- Le HTTP non chiffré n'est autorisé que dans la variante *debug* (`app/src/debug/AndroidManifest.xml`).

## 4 bis. Version Flutter

```bash
cd mobile
flutter pub get
flutter run            # émulateur Android démarré
```

Générer un APK de test : `flutter build apk --debug` (fichier `build/app/outputs/flutter-apk/app-debug.apk`).

## 5. Tests

```bash
# API : 78 vérifications (scénarios métier, autorisations, CRUD, dashboards)
cd backend
C:\xampp\php\php.exe tests/api_test.php

# Application Kotlin : tests unitaires (dates, échéances, tailles, libellés, mot de passe)
cd mobile-kotlin
.\gradlew.bat testDebugUnitTest

# Version Flutter : modèles, mise en forme, widgets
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
| Kotlin : « Le serveur ne répond pas » alors que l'API fonctionne | Autorisation réseau local refusée (Android 17) | L'accorder dans les paramètres Android de l'application |
| Kotlin : `JAVA_HOME is not set` en ligne de commande | Pas de JDK dans le PATH | Utiliser le JDK d'Android Studio (`jbr`, voir § 4) ou compiler depuis Android Studio |
| Heures relatives décalées (« à l'instant » au lieu de « il y a 1 h ») | Fuseau de l'émulateur différent de celui du PC | Régler le fuseau de l'émulateur (*Paramètres → Système → Date et heure*) comme celui du PC |
| Flutter : NDK introuvable | NDK 28.2 non installé | Installer le NDK (voir prérequis) |
| Livrable de démonstration introuvable (404) | Fichiers non copiés | Copier `database/demo_files/*.pdf` dans `backend/storage/uploads/` |

## 7. Tests de bout en bout (application Kotlin)

Joués sur l'émulateur Pixel 7 (Android 17) avec l'API locale ; chaque étape a été vérifiée dans MySQL.
Captures correspondantes dans [captures-kotlin/](captures-kotlin/).

| # | Scénario | Résultat vérifié en base |
|---|---|---|
| 1 | Le manager crée le projet « Portail fournisseurs » (2 membres) et la tâche « Formulaire de dépôt des factures » attribuée à Yassine | projet et tâche créés, notification d'attribution |
| 2 | L'employé passe la tâche « En cours » à 60 % avec un commentaire, puis dépose `rapport_conges_v1.pdf` avec une note | tâche `pending_review`, livrable v1 `submitted`, fichier stocké sous un nom aléatoire, manager notifié |
| 3 | Le manager ouvre le PDF depuis l'application et demande une correction commentée | livrable `correction_requested`, tâche `to_fix`, employé notifié |
| 4 | L'employé reçoit la notification, reprend la tâche (95 %) et dépose la v2 ; le manager la valide | v2 `approved`, tâche `done` à 100 % avec date de fin |
| 5 | Les dashboards manager et employé reflètent les changements | compteurs, avancement global (60 %) et par employé identiques aux requêtes SQL |

Vérifications complémentaires : « Se souvenir de mon e-mail », erreurs de saisie (connexion, nouveau compte,
mot de passe), restauration de la session au démarrage, écrans Équipe, Rôles, Historique et Paramètres
(test de connexion au serveur). Après les tests, `database/03_seed.sql` a été réexécuté et les fichiers de test
supprimés de `backend/storage/uploads/`.
