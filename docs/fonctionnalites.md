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

| # | Écran | Fichier | Contenu |
|---|---|---|---|
| 1 | Splash | `splash_screen.dart` | restaure la session et vérifie le jeton auprès de l'API |
| 2 | Connexion | `login_screen.dart` | validation des champs, erreurs du serveur, e-mail mémorisé |
| 3 | Dashboard employé | `employee_dashboard_screen.dart` | compteurs, taux d'avancement, échéances, livrables en attente, activité |
| 4 | Dashboard manager | `manager_dashboard_screen.dart` | projets actifs, compteurs, avancement global, répartition par statut, avancement par projet, charge par employé, retards |
| 5 | Projets | `projects_screen.dart` | en cours / archivés |
| 6 | Détail d'un projet | `project_detail_screen.dart` | informations, tâches, membres, activité, actions manager |
| — | Formulaire projet | `project_form_screen.dart` | création (avec membres) / modification |
| 7 | Tâches | `tasks_screen.dart` | recherche, filtres par statut et retard |
| 8 | Détail d'une tâche | `task_detail_screen.dart` | informations, livrables et décisions, commentaires, historique |
| — | Formulaire tâche | `task_form_screen.dart` | création / modification et attribution |
| 9 | Mise à jour d'une tâche | `task_update_screen.dart` | statut, avancement, commentaire |
| 10 | Dépôt de livrable | `deliverable_upload_screen.dart` | sélection du fichier, contrôles, note |
| 11 | Validation des livrables | `deliverables_screen.dart`, `deliverable_review_screen.dart` | liste à valider / historique ; ouverture du fichier ; décision commentée |
| 12 | Gestion des employés | `employees_screen.dart`, `employee_form_screen.dart` | recherche, filtres, création, fiche (charge, projets), modification, désactivation |
| 13 | Gestion des rôles | `roles_screen.dart` | rôles, permissions, changement de rôle |
| 14 | Notifications | `notifications_screen.dart` | non-lues, ouverture de l'élément concerné, tout marquer comme lu |
| 15 | Profil | `profile_screen.dart` | informations, statistiques personnelles, historique d'activité |
| 16 | Paramètres | `settings_screen.dart` | adresse du serveur (test de connexion), mot de passe, préférence de connexion |

Chaque écran gère le chargement, les erreurs (avec « Réessayer »), les listes vides, les confirmations des
actions sensibles et les messages de retour (SnackBar).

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

- Palette restreinte : fond neutre chaud `#F5F5F2`, surfaces blanches, texte `#15191E`, un seul accent vert « pin » `#1D5C52`.
- Statuts désaturés et toujours accompagnés d'un libellé (pas de couleur seule).
- Typographie IBM Plex Sans (licence OFL), chiffres tabulaires pour les indicateurs.
- Traits fins à la place des ombres, rayons de 4 px, listes structurées plutôt que grandes cartes.
- Graphiques uniquement utiles : barre de répartition par statut et barres d'avancement/charge.
