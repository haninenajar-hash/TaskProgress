import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Titre de section en petites capitales, avec action optionnelle à droite.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 8, 8),
      child: Row(
        children: [
          Expanded(child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.labelSmall)),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(actionLabel!, style: const TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

/// Bloc blanc à bordure fine, sans ombre : conteneur standard des listes.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry? padding;

  const Panel({super.key, required this.child, this.margin = const EdgeInsets.symmetric(horizontal: 16), this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: child,
    );
  }
}

/// Liste de widgets séparés par un trait fin.
class DividedColumn extends StatelessWidget {
  final List<Widget> children;
  const DividedColumn({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(const Divider());
      items.add(children[i]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items);
  }
}

/// Ligne « libellé : valeur » des écrans de détail.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const InfoRow(this.label, this.value, {super.key, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 130, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(
            child: Text(value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: valueColor, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

/// Barre de progression fine avec pourcentage.
class ProgressLine extends StatelessWidget {
  final int value;
  final bool showLabel;
  final Color? color;

  const ProgressLine(this.value, {super.key, this.showLabel = true, this.color});

  @override
  Widget build(BuildContext context) {
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: value.clamp(0, 100) / 100,
        minHeight: 4,
        color: color ?? (value >= 100 ? AppColors.done : AppColors.accent),
        backgroundColor: AppColors.surfaceMuted,
      ),
    );
    if (!showLabel) return bar;
    return Row(
      children: [
        Expanded(child: bar),
        const SizedBox(width: 10),
        SizedBox(
          width: 38,
          child: Text('$value %',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSecondary,
                  fontFeatures: [FontFeature.tabularFigures()])),
        ),
      ],
    );
  }
}
