import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/deliverable_tile.dart';
import '../widgets/layout.dart';
import '../widgets/rows.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';
import 'deliverable_review_screen.dart';
import 'deliverable_upload_screen.dart';
import 'task_form_screen.dart';
import 'task_update_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final int taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  Task? _task;
  bool _loading = true;
  String? _error;
  final _comment = TextEditingController();
  bool _sendingComment = false;

  bool get _isManager => SessionService.currentUser?.isManager ?? false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _task == null;
      _error = null;
    });
    try {
      final task = await ApiService.task(widget.taskId);
      if (mounted) setState(() => _task = task);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  Future<void> _sendComment() async {
    final body = _comment.text.trim();
    if (body.isEmpty) return;
    setState(() => _sendingComment = true);
    try {
      await ApiService.addComment(widget.taskId, body);
      _comment.clear();
      if (mounted) FocusScope.of(context).unfocus();
      await _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmAction(context,
        title: 'Supprimer la tâche',
        message: 'La tâche, ses commentaires et ses livrables seront supprimés définitivement.',
        confirmLabel: 'Supprimer',
        destructive: true);
    if (!ok) return;
    try {
      await ApiService.deleteTask(widget.taskId);
      if (!mounted) return;
      showMessage(context, 'Tâche supprimée.');
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editable = _task != null && !_task!.isArchived;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tâche'),
        actions: [
          if (_isManager && editable)
            PopupMenuButton<String>(
              onSelected: (v) => v == 'edit' ? _push(TaskFormScreen(task: _task)) : _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Modifier')),
                PopupMenuItem(value: 'delete', child: Text('Supprimer')),
              ],
            ),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load, child: _content()),
    );
  }

  Widget _content() {
    final t = _task!;
    final text = Theme.of(context).textTheme;
    final isAssignee = t.assigneeId == SessionService.currentUser?.id;
    final editable = !t.isArchived;
    final pending = t.deliverables.where((d) => d.isPending).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.projectName.toUpperCase(), style: text.labelSmall),
              const SizedBox(height: 6),
              Text(t.title, style: text.titleLarge),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TaskStatusTag(t.status),
                  PriorityTag(t.priority),
                  if (t.isOverdue) const Tag(label: 'En retard', color: AppColors.danger),
                ],
              ),
              const SizedBox(height: 16),
              ProgressLine(t.progress),
            ],
          ),
        ),
        const Divider(),
        Container(
          color: AppColors.surface,
          child: Column(children: [
            InfoRow('Responsable', t.assigneeName.isEmpty ? 'Non attribuée' : t.assigneeName),
            InfoRow('Créée par', '${t.createdByName}  ·  ${formatDate(t.createdAt)}'),
            InfoRow('Début', formatDate(t.startDate)),
            InfoRow('Échéance', '${formatDate(t.dueDate)}  (${dueLabel(t.dueDate, done: t.isDone)})',
                valueColor: t.isOverdue ? AppColors.danger : null),
            if (t.completedAt != null) InfoRow('Terminée le', formatDateTime(t.completedAt)),
          ]),
        ),
        const Divider(),
        if (editable) _actions(t, isAssignee, pending.isNotEmpty ? pending.first.id : null),
        const SectionHeader('Description'),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Text(t.description.isEmpty ? 'Aucune description.' : t.description, style: text.bodyMedium),
        ),
        const SectionHeader('Livrables attendus'),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Text(t.expectedDeliverables.isEmpty ? 'Non précisés.' : t.expectedDeliverables, style: text.bodyMedium),
        ),
        SectionHeader('Livrables déposés (${t.deliverables.length})'),
        Panel(
          child: t.deliverables.isEmpty
              ? const EmptyView(icon: Icons.upload_file_outlined, title: 'Aucun livrable déposé', compact: true)
              : DividedColumn(children: [
                  for (final d in t.deliverables)
                    DeliverableTile(
                      deliverable: d,
                      onReview: _isManager && d.isPending && editable
                          ? () => _push(DeliverableReviewScreen(deliverableId: d.id))
                          : null,
                    ),
                ]),
        ),
        SectionHeader('Commentaires (${t.comments.length})'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (t.comments.isEmpty)
                const EmptyView(icon: Icons.chat_bubble_outline, title: 'Aucun commentaire', compact: true)
              else
                DividedColumn(children: [for (final c in t.comments) _commentTile(c)]),
              if (editable) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _comment,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(hintText: 'Ajouter un commentaire'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Envoyer',
                        onPressed: _sendingComment ? null : _sendComment,
                        icon: _sendingComment
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send_outlined, color: AppColors.accent),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SectionHeader('Historique des modifications'),
        Panel(
          child: t.history.isEmpty
              ? const EmptyView(icon: Icons.history, title: 'Aucune modification', compact: true)
              : DividedColumn(children: [for (final a in t.history) ActivityTile(a, showProject: false)]),
        ),
      ],
    );
  }

  /// Actions disponibles selon le rôle et le statut de la tâche.
  Widget _actions(Task t, bool isAssignee, int? pendingDeliverableId) {
    final buttons = <Widget>[];
    String? info;
    if (_isManager) {
      if (pendingDeliverableId != null) {
        buttons.add(FilledButton.icon(
          onPressed: () => _push(DeliverableReviewScreen(deliverableId: pendingDeliverableId)),
          icon: const Icon(Icons.fact_check_outlined, size: 18),
          label: const Text('Examiner le livrable'),
        ));
      }
      buttons.add(OutlinedButton(
        onPressed: () => _push(TaskUpdateScreen(task: t, isManager: true)),
        child: const Text('Statut et avancement'),
      ));
    } else if (isAssignee) {
      if (t.isDone) {
        info = 'Tâche validée par le manager.';
      } else if (t.status == 'pending_review') {
        info = 'Livrable en attente de validation par le manager.';
      } else {
        buttons.add(FilledButton.icon(
          onPressed: () => _push(DeliverableUploadScreen(task: t)),
          icon: const Icon(Icons.upload_file_outlined, size: 18),
          label: const Text('Déposer un livrable'),
        ));
        buttons.add(OutlinedButton(
          onPressed: () => _push(TaskUpdateScreen(task: t, isManager: false)),
          child: const Text('Mettre à jour'),
        ));
      }
    }
    if (buttons.isEmpty && info == null) return const SizedBox.shrink();
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (info != null)
            Row(children: [
              const Icon(Icons.info_outline, size: 18, color: AppColors.inkSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text(info, style: Theme.of(context).textTheme.bodySmall)),
            ]),
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0 || info != null) const SizedBox(height: 10),
            buttons[i],
          ],
        ],
      ),
    );
  }

  Widget _commentTile(TaskComment c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(c.authorName, style: Theme.of(context).textTheme.titleSmall),
              if (c.authorRole == 'manager') ...[
                const SizedBox(width: 8),
                const Tag(label: 'Manager', color: AppColors.accent),
              ],
              const Spacer(),
              Text(timeAgo(c.createdAt), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          Text(c.body, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
