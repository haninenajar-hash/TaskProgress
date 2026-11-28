import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/labels.dart';

/// Grille d'indicateurs séparés par des traits fins (pas de cartes).
class StatGrid extends StatelessWidget {
  final List<StatItem> items;
  final int columns;

  const StatGrid({super.key, required this.items, this.columns = 2});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      final cells = <Widget>[];
      for (var c = 0; c < columns; c++) {
        final index = i + c;
        if (c > 0) cells.add(const VerticalDivider(width: 1));
        cells.add(Expanded(child: index < items.length ? items[index] : const SizedBox()));
      }
      if (rows.isNotEmpty) rows.add(const Divider());
      rows.add(IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells)));
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(children: rows),
    );
  }
}

class StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final VoidCallback? onTap;

  const StatItem({super.key, required this.label, required this.value, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: color ?? AppColors.ink,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Répartition des tâches par statut : une barre segmentée + légende chiffrée.
class StatusDistribution extends StatelessWidget {
  final Map<String, int> counts;
  const StatusDistribution({super.key, required this.counts});

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 10,
              child: total == 0
                  ? Container(color: AppColors.surfaceMuted)
                  : Row(
                      children: [
                        for (final status in taskStatuses)
                          if ((counts[status] ?? 0) > 0)
                            Expanded(flex: counts[status]!, child: Container(color: taskStatusColor(status))),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          for (final status in taskStatuses)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(width: 8, height: 8, color: taskStatusColor(status)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(taskStatusLabel(status), style: Theme.of(context).textTheme.bodyMedium)),
                  Text('${counts[status] ?? 0}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
                  SizedBox(
                    width: 48,
                    child: Text(total == 0 ? '0 %' : '${((counts[status] ?? 0) * 100 / total).round()} %',
                        textAlign: TextAlign.right, style: Theme.of(context).textTheme.bodySmall),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Barre horizontale proportionnelle (charge de travail, avancement…).
class MeterRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final double ratio;
  final String trailing;
  final Color color;
  final VoidCallback? onTap;

  const MeterRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.ratio,
    required this.trailing,
    this.color = AppColors.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall, overflow: TextOverflow.ellipsis)),
                Text(trailing,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
              ],
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: ratio.clamp(0, 1),
                minHeight: 4,
                color: color,
                backgroundColor: AppColors.surfaceMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
