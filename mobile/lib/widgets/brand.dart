import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Marque TaskProgress : un carré d'accent contenant trois barres d'avancement.
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final bar = size * 0.1;
    Widget line(double widthFactor, double opacity) => Container(
          width: size * 0.56 * widthFactor,
          height: bar,
          margin: EdgeInsets.symmetric(vertical: bar * 0.45),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(bar / 2),
          ),
        );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.only(left: size * 0.22),
      decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(size * 0.14)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [line(1, 1), line(0.72, 0.8), line(0.42, 0.6)],
      ),
    );
  }
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandMark(size: 36),
        const SizedBox(width: 12),
        Text('TaskProgress',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 22, letterSpacing: -0.4)),
      ],
    );
  }
}
