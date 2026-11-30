# TaskProgress — Mise en situation professionnelle

Support pour la section 3 du portfolio SAÉ « Conception et Déploiement d'une Solution Mobile ».

## 1. Présentation

**TaskProgress** est une application mobile de gestion de projets et de suivi des tâches pour une petite
entreprise. Le **manager** crée les projets, attribue les tâches et valide les livrables. L'**employé**
consulte ses missions, met à jour son avancement et dépose ses fichiers.

- Application Android native en **Kotlin** (`mobile-kotlin/`), plus une version Flutter conservée (`mobile/`).
- **API REST PHP** (`backend/`) et base **MariaDB/MySQL** (`database/`).
- Dépôt : https://github.com/haninenajar-hash/TaskProgress

## 2. Besoin identifié et problématique

Dans une équipe qui suit ses projets par e-mails, messages et tableurs, plusieurs problèmes reviennent :

- personne ne sait vraiment **qui fait quoi** ni **où en est** chaque tâche ;
- les livrables circulent en pièces jointes, **sans version ni validation tracée** ;
- les retards sont découverts trop tard ;
- le manager ne dispose d'**aucune vue d'ensemble chiffrée**.

**Problématique :** comment offrir aux managers et aux employés un outil mobile unique, sécurisé et
partagé, qui centralise les tâches, les livrables et leur validation, et qui donne des indicateurs fiables
calculés sur les données réelles ?

## 3. Solution proposée

| Besoin | Réponse dans l'application |
|---|---|
| Rôles différents | Deux espaces (Manager / Employé) avec des onglets adaptés ; droits vérifiés par le serveur |
| Savoir qui fait quoi | Projets, membres, tâches attribuées avec priorité, échéance, statut et avancement |
| Livrables traçables | Dépôt PDF, DOCX, XLSX, PNG ou JPG (10 Mo max), versions v1, v2…, décision commentée du manager |
| Cycle de validation | À faire → En cours → En validation → À corriger / Terminée (uniquement après validation) |
| Réactivité | Notifications : attribution, dépôt, décision, commentaire, échéance proche ou dépassée |
| Pilotage | Tableaux de bord calculés en SQL : compteurs, avancement global et par projet, charge par employé, retards |
| Traçabilité | Historique d'activité, commentaires sur les tâches |

## 4. Réalisation technique

```
Application Kotlin ──HTTP/JSON + jeton──▶ API REST PHP ──PDO (requêtes préparées)──▶ MariaDB (11 tables)
```

| Compétence | Mise en œuvre dans TaskProgress |
|---|---|
| **AC1 – UI/UX** | 20 écrans (Activities + layouts XML) ; Material 3, police IBM Plex Sans, une seule couleur d'accent ; états chargement, erreur, vide ; confirmations ; accessibilité (descriptions des icônes) |
| **AC2 – Développement** | Kotlin, cycle de vie (rafraîchissement dans `onResume`), `Intent`/`putExtra`, `ListView` + `ArrayAdapter`, appels réseau en arrière-plan (`HttpURLConnection`), gestion des erreurs et de la session expirée |
| **AC3 – Données** | Base relationnelle de 11 tables (clés étrangères, contraintes) ; API JSON ; `SharedPreferences` (jeton, « Se souvenir de mon e-mail ») ; fichiers stockés sous un nom aléatoire |
| **AC4 – Environnement** | Android Studio, Gradle, émulateur Android 17, XAMPP ; Git/GitHub (commits par étape) ; documentation d'installation |

**Sécurité :**
- mots de passe hachés (bcrypt) ;
- jeton de session aléatoire, stocké haché côté serveur, valable 7 jours ;
- requêtes préparées ;
- contrôle des fichiers (extension et type réel) ;
- aucun identifiant de base de données dans l'application mobile.

## 5. Tests et démonstration

- **API :** `php backend/tests/api_test.php`, 78 vérifications réussies (relancées le 30/11/2026).
- **Application Kotlin :** 6 tests unitaires et 5 scénarios joués sur l'émulateur, chaque étape vérifiée dans MySQL.

Ces 5 scénarios servent aussi de script de démonstration (environ 5 minutes). Comptes dans [comptes-de-test.md](comptes-de-test.md).

| Étape | Compte | Action | Capture |
|---|---|---|---|
| 1 | Manager (Sami) | Crée le projet « Portail fournisseurs » et une tâche pour Yassine | `captures-kotlin/03_nouveau_projet.png`, `05_nouvelle_tache.png` |
| 2 | Employé (Yassine) | Passe la tâche à 60 % puis dépose `rapport_conges_v1.pdf` | `09_mise_a_jour_tache.png`, `10_depot_livrable.png` |
| 3 | Manager | Ouvre le PDF et demande une correction commentée | `13_revue_livrable.png`, `14_demande_correction.png` |
| 4 | Employé puis manager | Notification, dépôt de la v2, validation : la tâche passe « Terminée » à 100 % | `16_notifications_employe.png`, `17_depot_v2.png`, `18_validation_v2.png` |
| 5 | Les deux | Les tableaux de bord reflètent les changements (identiques aux requêtes SQL) | `19_dashboard_manager_apres.png`, `20_dashboard_employe_apres.png` |

Avant une démonstration, réinitialiser les données : `mysql -u root taskprogress < database/03_seed.sql`.

## 6. Éléments pour l'auto-évaluation (section 4 du portfolio)

| Difficulté rencontrée | Solution apportée |
|---|---|
| L'application ne joignait pas le serveur sous Android 17 (« Le serveur ne répond pas ») | Diagnostic : nouvelle autorisation « réseau local » obligatoire pour une cible API 37. Ajout de `ACCESS_LOCAL_NETWORK` et de la demande à l'exécution |
| Ne pas exposer la base de données dans l'APK | Architecture en trois couches : l'application ne parle qu'à l'API, qui vérifie chaque droit |
| Garantir des tableaux de bord exacts | Indicateurs calculés en SQL, puis comparés à des requêtes directes pendant les tests |
| Réseau lent, dépendances Gradle indisponibles | Versions déjà en cache (Gradle 9.6, AGP 9.4.1), bibliothèques limitées à AndroidX et Material |
| Conflit entre `getTaskId()` d'Android et une propriété `taskId` | Renommage en `selectedTaskId` (lecture attentive des erreurs Kotlin) |

**Limites et perspectives :**
- API en HTTP local : un déploiement réel demande HTTPS et un hébergement ;
- notifications consultées dans l'application, sans notifications push (Firebase Cloud Messaging possible) ;
- pas de mode hors ligne : une mise en cache locale avec SQLite est envisageable ;
- heures relatives faussées si le téléphone et le serveur ne sont pas dans le même fuseau horaire : renvoyer des dates ISO avec fuseau ;
- tests de l'interface encore manuels : des tests Espresso sont envisageables.
