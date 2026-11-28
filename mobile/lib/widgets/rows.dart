import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import 'layout.dart';
import 'tags.dart';

/// Ligne de tâche utilisée dans les listes et les tableaux de bord.
class TaskRow extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final bool showProject;
  final bool showAssignee;

  const TaskRow({super.key, required this.task, required this.onTap, this.showProject = true, this.showAssignee = false});

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (showProject) task.projectName,
      if (showAssignee) (task.assigneeName.isEmpty ? 'Non attribuée' : task.assigneeName),
    ].join('  ·  ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(task.title, style: Theme.of(context).textTheme.titleSmall)),
                const SizedBox(width: 12),
                Text(dueLabel(task.dueDate, done: task.isDone),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: task.isOverdue ? AppColors.danger : AppColors.inkSecondary)),
              ],
            ),
            if (meta.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(meta, style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                TaskStatusTag(task.status),
                const SizedBox(width: 10),
                PriorityTag(task.priority),
                const SizedBox(width: 16),
                Expanded(child: ProgressLine(task.progress)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ligne de projet : nom, échéance, avancement et compteurs.
class ProjectRow extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;

  const ProjectRow({super.key, required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(project.name, style: Theme.of(context).textTheme.titleSmall)),
                ProjectStatusTag(project.status),
              ],
            ),
            const SizedBox(height: 4),
            Text('${formatDate(project.startDate)} → ${formatDate(project.endDate)}  ·  ${project.managerName}',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            ProgressLine(project.progress),
            const SizedBox(height: 8),
            Row(
              children: [
                _Count(Icons.checklist, '${project.doneCount}/${project.tasksCount} tâches'),
                const SizedBox(width: 16),
                _Count(Icons.group_outlined, '${project.membersCount} membres'),
                if (project.overdueCount > 0) ...[
                  const SizedBox(width: 16),
                  _Count(Icons.error_outline, '${project.overdueCount} en retard', color: AppColors.danger),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Count(this.icon, this.label, {this.color = AppColors.inkSecondary});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}

/// Ligne d'historique : action, détail, auteur et date.
class ActivityTile extends StatelessWidget {
  final Activity activity;
  final bool showProject;

  const ActivityTile(this.activity, {super.key, this.showProject = true});

  @override
  Widget build(BuildContext context) {
    final change = (activity.oldValue != null && activity.newValue != null)
        ? '${_value(activity.action, activity.oldValue!)} → ${_value(activity.action, activity.newValue!)}'
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: AppColors.lineStrong, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(activity.details.isEmpty ? activityLabel(activity.action) : activity.details,
                    style: Theme.of(context).textTheme.bodyMedium),
                if (change != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(change, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary)),
                  ),
                const SizedBox(height: 2),
                Text(
                  [
                    activity.actorName,
                    if (showProject && activity.projectName.isNotEmpty) activity.projectName,
                    timeAgo(activity.createdAt),
                  ].where((s) => s.isNotEmpty).join('  ·  '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _value(String action, String value) {
    if (action == 'progress_changed') return '$value %';
    if (action == 'status_changed' || action == 'project_status_changed') {
      return taskStatuses.contains(value) ? taskStatusLabel(value) : projectStatusLabel(value);
    }
    if (action == 'deliverable_reviewed') return deliverableStatusLabel(value);
    if (action == 'role_changed') return roleLabel(value);
    if (action == 'user_status_changed') return value == 'active' ? 'Actif' : 'Inactif';
    return value;
  }
}
