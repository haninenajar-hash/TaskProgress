import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/labels.dart';

/// Étiquette discrète : pastille de couleur + libellé.
class Tag extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;

  const Tag({super.key, required this.label, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.10) : Colors.transparent,
        border: Border.all(color: color.withValues(alpha: filled ? 0.0 : 0.35)),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color, height: 1.2)),
        ],
      ),
    );
  }
}

class TaskStatusTag extends StatelessWidget {
  final String status;
  const TaskStatusTag(this.status, {super.key});

  @override
  Widget build(BuildContext context) => Tag(label: taskStatusLabel(status), color: taskStatusColor(status), filled: true);
}

class PriorityTag extends StatelessWidget {
  final String priority;
  const PriorityTag(this.priority, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = priorityColor(priority);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(priority == 'critical' || priority == 'high' ? Icons.keyboard_double_arrow_up : Icons.drag_handle,
            size: 14, color: color),
        const SizedBox(width: 2),
        Text(priorityLabel(priority), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: color)),
      ],
    );
  }
}

class ProjectStatusTag extends StatelessWidget {
  final String status;
  const ProjectStatusTag(this.status, {super.key});

  @override
  Widget build(BuildContext context) => Tag(label: projectStatusLabel(status), color: projectStatusColor(status));
}

class DeliverableStatusTag extends StatelessWidget {
  final String status;
  const DeliverableStatusTag(this.status, {super.key});

  @override
  Widget build(BuildContext context) =>
      Tag(label: deliverableStatusLabel(status), color: deliverableStatusColor(status), filled: true);
}

/// Avatar carré à initiales (pas de photo de profil).
class InitialsAvatar extends StatelessWidget {
  final String initials;
  final double size;
  final bool muted;

  const InitialsAvatar(this.initials, {super.key, this.size = 34, this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: muted ? AppColors.surfaceMuted : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Text(initials,
          style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w600,
              color: muted ? AppColors.inkTertiary : AppColors.accent)),
    );
  }
}
