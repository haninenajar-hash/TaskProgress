import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// Libellés et couleurs des valeurs métier (statuts, priorités, rôles).

const taskStatuses = ['todo', 'in_progress', 'pending_review', 'to_fix', 'done'];

String taskStatusLabel(String status) => switch (status) {
      'todo' => 'À faire',
      'in_progress' => 'En cours',
      'pending_review' => 'En validation',
      'to_fix' => 'À corriger',
      'done' => 'Terminée',
      _ => status,
    };

Color taskStatusColor(String status) => switch (status) {
      'todo' => AppColors.todo,
      'in_progress' => AppColors.inProgress,
      'pending_review' => AppColors.pendingReview,
      'to_fix' => AppColors.toFix,
      'done' => AppColors.done,
      _ => AppColors.inkTertiary,
    };

const priorities = ['low', 'medium', 'high', 'critical'];

String priorityLabel(String priority) => switch (priority) {
      'low' => 'Basse',
      'medium' => 'Normale',
      'high' => 'Haute',
      'critical' => 'Critique',
      _ => priority,
    };

Color priorityColor(String priority) => switch (priority) {
      'critical' => AppColors.danger,
      'high' => AppColors.pendingReview,
      'medium' => AppColors.inkSecondary,
      _ => AppColors.inkTertiary,
    };

const projectStatuses = ['planned', 'active', 'on_hold', 'completed'];

String projectStatusLabel(String status) => switch (status) {
      'planned' => 'Planifié',
      'active' => 'Actif',
      'on_hold' => 'En pause',
      'completed' => 'Terminé',
      'archived' => 'Archivé',
      _ => status,
    };

Color projectStatusColor(String status) => switch (status) {
      'active' => AppColors.accent,
      'planned' => AppColors.inProgress,
      'on_hold' => AppColors.pendingReview,
      'completed' => AppColors.done,
      _ => AppColors.inkTertiary,
    };

String deliverableStatusLabel(String status) => switch (status) {
      'submitted' => 'En attente',
      'approved' => 'Validé',
      'rejected' => 'Refusé',
      'correction_requested' => 'Correction demandée',
      _ => status,
    };

Color deliverableStatusColor(String status) => switch (status) {
      'submitted' => AppColors.pendingReview,
      'approved' => AppColors.done,
      'rejected' => AppColors.danger,
      'correction_requested' => AppColors.toFix,
      _ => AppColors.inkTertiary,
    };

String roleLabel(String role) => role == 'manager' ? 'Manager' : 'Employé';

IconData notificationIcon(String type) => switch (type) {
      'task_assigned' => Icons.assignment_ind_outlined,
      'task_updated' => Icons.edit_note_outlined,
      'deadline_soon' => Icons.schedule_outlined,
      'deadline_overdue' => Icons.error_outline,
      'deliverable_submitted' => Icons.upload_file_outlined,
      'deliverable_approved' => Icons.task_alt,
      'deliverable_rejected' => Icons.block_outlined,
      'correction_requested' => Icons.replay_outlined,
      'comment_added' => Icons.chat_bubble_outline,
      'project_added' => Icons.folder_open_outlined,
      _ => Icons.notifications_none,
    };

/// Libellé lisible d'une ligne d'historique.
String activityLabel(String action) => switch (action) {
      'project_created' => 'Projet créé',
      'project_updated' => 'Projet modifié',
      'project_status_changed' => 'Statut du projet modifié',
      'project_archived' => 'Projet archivé',
      'project_deleted' => 'Projet supprimé',
      'member_added' => 'Membre ajouté',
      'member_removed' => 'Membre retiré',
      'task_created' => 'Tâche créée',
      'task_updated' => 'Tâche modifiée',
      'task_deleted' => 'Tâche supprimée',
      'status_changed' => 'Statut modifié',
      'progress_changed' => 'Avancement modifié',
      'assignee_changed' => 'Responsable modifié',
      'comment_added' => 'Commentaire',
      'deliverable_submitted' => 'Livrable déposé',
      'deliverable_reviewed' => 'Livrable examiné',
      'user_created' => 'Compte créé',
      'role_changed' => 'Rôle modifié',
      'user_status_changed' => 'Statut du compte modifié',
      'password_changed' => 'Mot de passe modifié',
      _ => action,
    };
