# Comptes de démonstration

> **Uniquement pour les tests et la démonstration.** Ces comptes sont créés par `database/03_seed.sql`.
> Ils ne doivent jamais exister sur une base de production : en production, créez les comptes depuis
> l'écran *Équipe* avec des mots de passe propres à chaque personne.

Mot de passe de tous les comptes de démonstration : **`Demo2026!`** (stocké haché avec bcrypt).

| Rôle | Nom | E-mail | Particularité |
|---|---|---|---|
| Manager | Sami Ben Ali | sami.benali@taskprogress.test | Dirige « Refonte du portail client », « Application de suivi logistique » et le projet archivé « Audit sécurité 2026 » ; un livrable l'attend |
| Manager | Leila Mansouri | leila.mansouri@taskprogress.test | Dirige « Migration ERP comptable » (permet de vérifier qu'un manager ne voit pas les projets d'un autre) |
| Employé | Yassine Trabelsi | yassine.trabelsi@taskprogress.test | Une tâche « À corriger », une tâche en retard, une tâche à faire |
| Employé | Amira Gharbi | amira.gharbi@taskprogress.test | Un livrable validé, un livrable en attente de validation |
| Employé | Karim Haddad | karim.haddad@taskprogress.test | Tâches en cours sur trois projets |
| Employé | Nour Jebali | nour.jebali@taskprogress.test | Membre de trois projets dont le projet archivé |
| Employé | Mehdi Saidi | mehdi.saidi@taskprogress.test | **Compte désactivé** : la connexion est refusée |

Les dates sont calculées à partir du jour d'exécution du script : il y a toujours des tâches en retard,
des échéances proches et des tâches à venir.

## Configuration de production

- Identifiants de la base : `backend/config.php` (non versionné), compte MySQL dédié `taskprogress_app`
  limité à `SELECT, INSERT, UPDATE, DELETE` sur la base `taskprogress`.
- Ne pas exécuter `03_seed.sql` ; créer le premier manager directement en base avec un mot de passe haché
  (`php -r "echo password_hash('MotDePasse', PASSWORD_BCRYPT);"`), puis gérer les comptes depuis l'application.
