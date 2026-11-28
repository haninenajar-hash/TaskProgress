import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Champ de date : ouvre le calendrier, affiche JJ/MM/AAAA.
class DateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? errorText;
  final DateTime? firstDate;

  const DateField({super.key, required this.label, required this.value, required this.onChanged, this.errorText, this.firstDate});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? now,
          firstDate: firstDate ?? DateTime(now.year - 2),
          lastDate: DateTime(now.year + 5),
          locale: const Locale('fr'),
          helpText: label,
          cancelText: 'Annuler',
          confirmText: 'Valider',
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(value == null ? 'Choisir une date' : formatDate(value),
            style: TextStyle(color: value == null ? AppColors.inkTertiary : AppColors.ink, fontSize: 14)),
      ),
    );
  }
}

/// Sélecteur segmenté sobre (ex. filtres, priorité).
class SegmentPicker<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  const SegmentPicker({super.key, required this.options, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.lineStrong),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        color: AppColors.surface,
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) Container(width: 1, height: 38, color: AppColors.line),
            Expanded(
              child: InkWell(
                onTap: () => onChanged(options[i].$1),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  color: options[i].$1 == selected ? AppColors.accentSoft : null,
                  child: Text(options[i].$2,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: options[i].$1 == selected ? FontWeight.w600 : FontWeight.w500,
                          color: options[i].$1 == selected ? AppColors.accent : AppColors.inkSecondary)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Filtres horizontaux défilants (statuts).
class FilterBar extends StatelessWidget {
  final List<(String, String)> filters;
  final String selected;
  final ValueChanged<String> onChanged;

  const FilterBar({super.key, required this.filters, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final active = filters[i].$1 == selected;
          return InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            onTap: () => onChanged(filters[i].$1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? AppColors.ink : AppColors.surface,
                border: Border.all(color: active ? AppColors.ink : AppColors.lineStrong),
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Text(filters[i].$2,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: active ? Colors.white : AppColors.inkSecondary)),
            ),
          );
        },
      ),
    );
  }
}

/// Bouton principal avec indicateur de chargement intégré.
class SubmitButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const SubmitButton({super.key, required this.label, required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Text(label),
    );
  }
}
