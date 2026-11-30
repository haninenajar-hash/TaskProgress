# Fonctionnalités et écrans

## Profils

| Fonctionnalité | Employé | Manager |
|---|:-:|:-:|
| Connexion, « Se souvenir de mon e-mail », déconnexion | ✓ | ✓ |
| Tableau de bord personnalisé | ✓ | ✓ |
| Consulter les projets | ses projets | ses projets dirigés |
| Créer, modifier, archiver, supprimer un projet ; gérer les membres | | ✓ |
| Consulter les tâches | attribuées | toutes celles de ses projets |
| Créer, modifier, attribuer, supprimer une tâche | | ✓ |
| Mettre à jour le statut et l'avancement | À faire / En cours | tous les statuts |
| Commenter une tâche | ✓ | ✓ |
| Déposer un livrable (PDF, DOCX, XLSX, PNG, JPG) | ✓ | |
| Télécharger / ouvrir un livrable | ses livrables | ceux de ses projets |
| Valider, refuser, demander une correction | | ✓ |
| Notifications | ✓ | ✓ |
| Historique d'activité | le sien | ses projets |
| Gérer les comptes et les rôles | | ✓ |
| Paramètres (serveur, mot de passe) | ✓ | ✓ |

## Écrans

| # | Écran | Kotlin (`mobile-kotlin/`) | Flutter (`mobile/`) | Contenu |
|---|---|---|---|---|
| 1 | Splash | `SplashActivity` | `splash_screen.dart` | restaure la session et vérifie le jeton auprès de l'API |
| 2 | Connexion | `LoginActivity` | `login_screen.dart` | validation des champs, erreurs du serveur, e-mail mémorisé |
| 3 | Dashboard employé | `DashboardActivity` | `employee_dashboard_screen.dart` | compteurs, taux d'avancement, échéances, livrables en attente, activité |
| 4 | Dashboard manager | `DashboardActivity` | `manager_dashboard_screen.dart` | projets actifs, compteurs, avancement global, répartition par statut, avancement par projet, charge par employé, retards |
| 5 | Projets | `ProjectsActivity` | `projects_screen.dart` | en cours / archivés |
| 6 | Détail d'un projet | `ProjectDetailActivity` | `project_detail_screen.dart` | informations, tâches, membres, activité, actions manager |
| — | Formulaire projet | `ProjectFormActivity` | `project_form_screen.dart` | création (avec membres) / modification |
| 7 | Tâches | `TasksActivity` | `tasks_screen.dart` | recherche, filtres par statut et retard |
| 8 | Détail d'une tâche | `TaskDetailActivity` | `task_detail_screen.dart` | informations, livrables et décisions, commentaires, historique |
| — | Formulaire tâche | `TaskFormActivity` | `task_form_screen.dart` | création / modification et attribution |
| 9 | Mise à jour d'une tâche | `TaskUpdateActivity` | `task_update_screen.dart` | statut, avancement, commentaire |
| 10 | Dépôt de livrable | `DeliverableUploadActivity` | `deliverable_upload_screen.dart` | sélection du fichier, contrôles, note |
| 11 | Validation des livrables | `DeliverablesActivity`, `DeliverableReviewActivity` | `deliverables_screen.dart`, `deliverable_review_screen.dart` | liste à valider / historique ; ouverture du fichier ; décision commentée |
| 12 | Gestion des employés | `TeamActivity`, `EmployeeFormActivity` | `employees_screen.dart`, `employee_form_screen.dart` | recherche, filtres, création, fiche (charge, projets), modification, désactivation |
| 13 | Gestion des rôles | `RolesActivity` | `roles_screen.dart` | rôles, permissions, changement de rôle |
| 14 | Notifications | `NotificationsActivity` | `notifications_screen.dart` | non-lues, ouverture de l'élément concerné, tout marquer comme lu |
| 15 | Profil | `ProfileActivity`, `HistoryActivity` | `profile_screen.dart` | informations, statistiques personnelles, historique d'activité |
| 16 | Paramètres | `SettingsActivity` | `settings_screen.dart` | adresse du serveur (test de connexion), mot de passe, préférence de connexion |

Chaque écran gère le chargement, les erreurs (avec « Réessayer »), les listes vides, les confirmations des
actions sensibles et les messages de retour (Toast / SnackBar).

### Organisation de l'application Kotlin

Une `Activity` par écran avec son layout XML (`res/layout/`), navigation par `Intent` + `putExtra`, comme dans les TP :

| Dossier | Rôle |
|---|---|
| `data/Api.kt` | appels HTTP (`HttpURLConnection`) vers l'API, lecture JSON (`org.json`), envoi des fichiers en *multipart*, exécution en arrière-plan puis retour sur le fil principal |
| `data/Session.kt` | `SharedPreferences` : jeton de session, utilisateur, adresse du serveur, « Se souvenir de mon e-mail » |
| `data/*.kt` | modèles (`User`, `Project`, `Task`, `Deliverable`, `AppNotification`…) construits depuis le JSON |
| `ui/BaseActivity.kt` | barre du haut, onglets selon le rôle, cloche des notifications, gestion de la session expirée, autorisation réseau local |
| `ui/Adapters.kt` | `ArrayAdapter` des listes (`ListView`) : tâches, projets, employés, notifications, livrables |
| `ui/Format.kt`, `ui/Views.kt`, `ui/Forms.kt` | mise en forme (dates, statuts, couleurs), petits composants réutilisés, champs de formulaire |

## Notifications

| Événement | Destinataire |
|---|---|
| Attribution d'une tâche, ajout à un projet | employé |
| Modification d'une tâche par le manager | employé responsable |
| Mise à jour d'une tâche par l'employé | manager du projet |
| Échéance dans 2 jours ou moins / dépassée | employé (et manager pour les retards) |
| Dépôt d'un livrable | manager |
| Livrable validé, refusé, correction demandée | employé |
| Commentaire | employé (commentaire du manager) ou manager |

Les alertes d'échéance sont générées par le serveur à la consultation (une seule fois par tâche).

## Identité visuelle

Maquettes de référence (21 écrans + design system, importables dans Figma) : [design/](../design/) (aperçu : `design/apercu.html`).

- Palette « Nature · Bleu » : Abysse `#00334A` (en-têtes, titres), Océan `#007FA9` (couleur principale),
  Lagon `#82CFD8` (anneaux, sélection), Aqua `#9CD2D5` (avatars), Brume `#CEDDDE` ; fond `#F3F7F7`, surfaces blanches.
- Rouge `#D64545` et vert `#2E9E6B` réservés aux états (retard, à corriger, erreur / terminée, validé).
- En-têtes sombres prolongés sous la barre d'état (connexion, tableaux de bord, profil) ; anneau d'avancement.
- Cartes blanches à bord fin (rayon 16), puces de statut en pilule toujours accompagnées d'un libellé.
- Typographie IBM Plex Sans (licence OFL), chiffres tabulaires pour les indicateurs.
