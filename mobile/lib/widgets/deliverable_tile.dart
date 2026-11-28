import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../models/deliverable.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import 'states.dart';
import 'tags.dart';

/// Télécharge le livrable via l'API (contrôle d'accès) puis l'ouvre avec l'application du téléphone.
Future<void> openDeliverable(BuildContext context, Deliverable deliverable) async {
  showMessage(context, 'Téléchargement de ${deliverable.originalName}…');
  try {
    final path = await ApiService.downloadDeliverable(deliverable);
    final result = await OpenFilex.open(path, type: deliverable.mimeType);
    if (!context.mounted) return;
    if (result.type == ResultType.noAppToOpen) {
      showMessage(context, 'Aucune application installée ne peut ouvrir ce type de fichier.', error: true);
    } else if (result.type != ResultType.done) {
      showMessage(context, "Le fichier a été téléchargé mais n'a pas pu être ouvert.", error: true);
    } else {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
  } on ApiException catch (e) {
    if (context.mounted) showMessage(context, e.message, error: true);
  }
}

IconData fileIcon(String extension) => switch (extension.toLowerCase()) {
      'pdf' => Icons.picture_as_pdf_outlined,
      'png' || 'jpg' || 'jpeg' => Icons.image_outlined,
      'xlsx' => Icons.table_chart_outlined,
      _ => Icons.description_outlined,
    };

/// Livrable avec son statut et l'historique des décisions du manager.
class DeliverableTile extends StatelessWidget {
  final Deliverable deliverable;
  final VoidCallback? onReview;

  const DeliverableTile({super.key, required this.deliverable, this.onReview});

  @override
  Widget build(BuildContext context) {
    final d = deliverable;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => openDeliverable(context, d),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(fileIcon(d.extension), color: AppColors.inkSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.originalName, style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text('v${d.version}  ·  ${formatFileSize(d.sizeBytes)}  ·  ${d.uploadedByName}  ·  ${formatDateTime(d.submittedAt)}',
                          style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                DeliverableStatusTag(d.status),
              ],
            ),
            if (d.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 8),
                child: Text('« ${d.note} »', style: text.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
              ),
            for (final r in d.reviews)
              Container(
                margin: const EdgeInsets.only(left: 36, top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  border: Border(left: BorderSide(color: deliverableStatusColor(r.decision), width: 2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${deliverableStatusLabel(r.decision)} par ${r.reviewerName}  ·  ${formatDateTime(r.reviewedAt)}',
                        style: text.labelMedium),
                    if (r.comment.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(r.comment, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(left: 36, top: 8),
              child: Row(
                children: [
                  const Icon(Icons.open_in_new, size: 14, color: AppColors.accent),
                  const SizedBox(width: 4),
                  const Text('Ouvrir', style: TextStyle(fontSize: 12.5, color: AppColors.accent, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  if (onReview != null)
                    FilledButton(
                      onPressed: onReview,
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 34)),
                      child: const Text('Examiner'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
