import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/labels.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';

/// Mise à jour du statut, de l'avancement et ajout d'un commentaire.
/// L'employé ne peut choisir que « À faire » ou « En cours » : « Terminée » dépend de la validation du manager.
class TaskUpdateScreen extends StatefulWidget {
  final Task task;
  final bool isManager;
  const TaskUpdateScreen({super.key, required this.task, required this.isManager});

  @override
  State<TaskUpdateScreen> createState() => _TaskUpdateScreenState();
}

class _TaskUpdateScreenState extends State<TaskUpdateScreen> {
  late String _status = widget.task.status;
  late double _progress = widget.task.progress.toDouble();
  final _comment = TextEditingController();
  bool _saving = false;

  List<String> get _allowedStatuses => widget.isManager ? taskStatuses : const ['todo', 'in_progress'];

  Future<void> _save() async {
    final statusChanged = _status != widget.task.status;
    final progressChanged = _progress.round() != widget.task.progress;
    if (!statusChanged && !progressChanged && _comment.text.trim().isEmpty) {
      showMessage(context, 'Aucune modification à enregistrer.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.updateProgress(
        widget.task.id,
        status: statusChanged ? _status : null,
        progress: progressChanged ? _progress.round() : null,
        comment: _comment.text,
      );
      if (!mounted) return;
      showMessage(context, 'Tâche mise à jour.');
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
    final text = Theme.of(context).textTheme;
    final currentNotSelectable = !_allowedStatuses.contains(widget.task.status);
    return Scaffold(
      appBar: AppBar(title: const Text('Mettre à jour la tâche')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(widget.task.title, style: text.titleMedium),
          ),
          const SectionHeader('Statut'),
          Panel(
            child: RadioGroup<String>(
              groupValue: _status,
              onChanged: (v) => setState(() => _status = v ?? _status),
              child: Column(
                children: [
                  if (currentNotSelectable)
                    ListTile(
                      leading: const Icon(Icons.radio_button_checked, color: AppColors.inkTertiary),
                      title: Text('${taskStatusLabel(widget.task.status)} (statut actuel)'),
                      subtitle: const Text('Choisissez un nouveau statut ci-dessous pour reprendre la tâche.'),
                    ),
                  for (final s in _allowedStatuses)
                    RadioListTile<String>(
                      value: s,
                      title: Row(children: [
                        Container(width: 8, height: 8, color: taskStatusColor(s)),
                        const SizedBox(width: 10),
                        Text(taskStatusLabel(s)),
                      ]),
                    ),
                ],
              ),
            ),
          ),
          if (!widget.isManager)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Le passage en « Terminée » se fait après validation de votre livrable par le manager.',
                style: text.bodySmall,
              ),
            ),
          const SectionHeader('Avancement'),
          Panel(
            padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _progress,
                    min: 0,
                    max: 100,
                    divisions: 20,
                    label: '${_progress.round()} %',
                    onChanged: (v) => setState(() => _progress = v),
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text('${_progress.round()} %',
                      textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                ),
              ],
            ),
          ),
          const SectionHeader('Commentaire (facultatif)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _comment,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(hintText: 'Précisez ce qui a été fait ou ce qui bloque'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SubmitButton(label: 'Enregistrer', loading: _saving, onPressed: _save),
          ),
        ],
      ),
    );
  }
}
