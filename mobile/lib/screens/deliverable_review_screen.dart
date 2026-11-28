import 'package:flutter/material.dart';

import '../models/deliverable.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import '../widgets/deliverable_tile.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';
import 'task_detail_screen.dart';

/// Examen d'un livrable : consultation du fichier puis décision du manager.
class DeliverableReviewScreen extends StatefulWidget {
  final int deliverableId;
  const DeliverableReviewScreen({super.key, required this.deliverableId});

  @override
  State<DeliverableReviewScreen> createState() => _DeliverableReviewScreenState();
}

class _DeliverableReviewScreenState extends State<DeliverableReviewScreen> {
  Deliverable? _deliverable;
  bool _loading = true;
  String? _error;
  String _decision = 'approved';
  final _comment = TextEditingController();
  String? _commentError;
  bool _saving = false;

  static const _decisions = ['approved', 'correction_requested', 'rejected'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await ApiService.deliverable(widget.deliverableId);
      if (mounted) setState(() => _deliverable = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _decisionLabel(String d) => switch (d) {
        'approved' => 'Valider le livrable',
        'correction_requested' => 'Demander une correction',
        _ => 'Refuser le livrable',
      };

  Future<void> _submit() async {
    final comment = _comment.text.trim();
    if (_decision != 'approved' && comment.isEmpty) {
      setState(() => _commentError = 'Expliquez à l\'employé ce qui doit être corrigé.');
      return;
    }
    setState(() => _commentError = null);
    final ok = await confirmAction(
      context,
      title: _decisionLabel(_decision),
      message: _decision == 'approved'
          ? 'La tâche sera marquée comme terminée (100 %).'
          : 'La tâche repassera en « À corriger » et l\'employé sera notifié.',
      confirmLabel: 'Confirmer',
      destructive: _decision == 'rejected',
    );
    if (!ok) return;
    setState(() => _saving = true);
    try {
      await ApiService.reviewDeliverable(widget.deliverableId, _decision, comment);
      if (!mounted) return;
      showMessage(context, 'Décision enregistrée. L\'employé a été notifié.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Examiner le livrable')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _content(),
    );
  }

  Widget _content() {
    final d = _deliverable!;
    final text = Theme.of(context).textTheme;
    final canReview = d.isPending && (SessionService.currentUser?.isManager ?? false);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.projectName.toUpperCase(), style: text.labelSmall),
              const SizedBox(height: 4),
              Text(d.taskTitle, style: text.titleMedium),
              const SizedBox(height: 8),
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30)),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: d.taskId))),
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('Voir la tâche'),
              ),
            ],
          ),
        ),
        const Divider(),
        const SectionHeader('Document'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                leading: Icon(fileIcon(d.extension), color: AppColors.inkSecondary),
                title: Text(d.originalName, style: text.titleSmall),
                subtitle: Text('${d.extension}  ·  ${formatFileSize(d.sizeBytes)}  ·  version ${d.version}'),
                trailing: DeliverableStatusTag(d.status),
              ),
              const Divider(),
              InfoRow('Déposé par', d.uploadedByName),
              InfoRow('Déposé le', formatDateTime(d.submittedAt)),
              if (d.note.isNotEmpty) InfoRow('Note', d.note),
              Padding(
                padding: const EdgeInsets.all(16),
                child: OutlinedButton.icon(
                  onPressed: () => openDeliverable(context, d),
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Télécharger et ouvrir'),
                ),
              ),
            ],
          ),
        ),
        if (d.reviews.isNotEmpty) ...[
          const SectionHeader('Décisions précédentes'),
          Panel(
            child: DividedColumn(children: [
              for (final r in d.reviews)
                ListTile(
                  title: Text(deliverableStatusLabel(r.decision),
                      style: TextStyle(color: deliverableStatusColor(r.decision), fontWeight: FontWeight.w600)),
                  subtitle: Text('${r.comment.isEmpty ? 'Sans commentaire' : r.comment}\n${r.reviewerName}  ·  ${formatDateTime(r.reviewedAt)}'),
                  isThreeLine: true,
                ),
            ]),
          ),
        ],
        if (canReview) ...[
          const SectionHeader('Décision'),
          Panel(
            child: RadioGroup<String>(
              groupValue: _decision,
              onChanged: (v) => setState(() => _decision = v ?? _decision),
              child: Column(
                children: [
                  for (final option in _decisions)
                    RadioListTile<String>(
                      value: option,
                      title: Text(_decisionLabel(option)),
                      subtitle: Text(switch (option) {
                        'approved' => 'La tâche passe à « Terminée ».',
                        'correction_requested' => 'L\'employé doit déposer une nouvelle version.',
                        _ => 'Le livrable ne convient pas ; la tâche repasse à corriger.',
                      }),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: TextField(
              controller: _comment,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: _decision == 'approved' ? 'Commentaire (facultatif)' : 'Commentaire *',
                alignLabelWithHint: true,
                errorText: _commentError,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SubmitButton(label: 'Enregistrer la décision', loading: _saving, onPressed: _submit),
          ),
        ] else if (!d.isPending)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Ce livrable a déjà été traité.', style: text.bodySmall),
          ),
      ],
    );
  }
}
