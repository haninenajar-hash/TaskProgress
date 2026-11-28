import 'package:flutter/material.dart';

import '../models/project.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/layout.dart';
import '../widgets/rows.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';
import 'project_form_screen.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

class ProjectDetailScreen extends StatefulWidget {
  final int projectId;
  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  Project? _project;
  bool _loading = true;
  String? _error;

  bool get _isManager => SessionService.currentUser?.isManager ?? false;
  bool get _canEdit => _isManager && !(_project?.isArchived ?? true);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _project == null;
      _error = null;
    });
    try {
      final project = await ApiService.project(widget.projectId);
      if (mounted) setState(() => _project = project);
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

  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (!mounted) return;
      showMessage(context, success);
      _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  Future<void> _onMenu(String value) async {
    final project = _project!;
    switch (value) {
      case 'edit':
        _push(ProjectFormScreen(project: project));
      case 'archive':
        final ok = await confirmAction(context,
            title: 'Archiver le projet',
            message: '« ${project.name} » passera en lecture seule. Ses tâches restent consultables.',
            confirmLabel: 'Archiver');
        if (ok) _run(() => ApiService.archiveProject(project.id), 'Projet archivé.');
      case 'delete':
        final ok = await confirmAction(context,
            title: 'Supprimer le projet',
            message: 'Cette action est définitive. Seul un projet sans tâche peut être supprimé.',
            confirmLabel: 'Supprimer',
            destructive: true);
        if (!ok) return;
        try {
          await ApiService.deleteProject(project.id);
          if (!mounted) return;
          showMessage(context, 'Projet supprimé.');
          Navigator.pop(context);
        } on ApiException catch (e) {
          if (mounted) showMessage(context, e.message, error: true);
        }
    }
  }

  Future<void> _addMember() async {
    List<AppUser> employees;
    try {
      employees = await ApiService.users(role: 'employee', status: 'active');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
      return;
    }
    final memberIds = _project!.members.map((m) => m.id).toSet();
    final candidates = employees.where((e) => !memberIds.contains(e.id)).toList();
    if (!mounted) return;
    final selected = await showModalBottomSheet<AppUser>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('Ajouter un membre', style: Theme.of(context).textTheme.titleMedium),
            ),
            const Divider(),
            if (candidates.isEmpty)
              const EmptyView(icon: Icons.group_outlined, title: 'Tous les employés actifs sont déjà membres', compact: true)
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final e in candidates)
                      ListTile(
                        leading: InitialsAvatar(e.initials),
                        title: Text(e.fullName),
                        subtitle: Text('${e.jobTitle}  ·  ${e.department}'),
                        onTap: () => Navigator.pop(context, e),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      _run(() => ApiService.addMember(_project!.id, selected.id), '${selected.fullName} a été ajouté au projet.');
    }
  }

  Future<void> _removeMember(ProjectMember member) async {
    final ok = await confirmAction(context,
        title: 'Retirer du projet',
        message: 'Retirer ${member.fullName} de « ${_project!.name} » ?',
        confirmLabel: 'Retirer',
        destructive: true);
    if (ok) _run(() => ApiService.removeMember(_project!.id, member.id), '${member.fullName} a été retiré du projet.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Projet'),
        actions: [
          if (_canEdit)
            PopupMenuButton<String>(
              onSelected: _onMenu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Modifier')),
                PopupMenuItem(value: 'archive', child: Text('Archiver')),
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
    final p = _project!;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (p.isArchived)
          Container(
            color: AppColors.surfaceMuted,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text('Projet archivé : lecture seule.', style: text.bodySmall),
          ),
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(p.name, style: text.titleLarge)),
                  const SizedBox(width: 12),
                  ProjectStatusTag(p.status),
                ],
              ),
              if (p.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(p.description, style: text.bodyMedium?.copyWith(color: AppColors.inkSecondary)),
              ],
              const SizedBox(height: 16),
              ProgressLine(p.progress),
              const SizedBox(height: 6),
              Text('${p.doneCount}/${p.tasksCount} tâches terminées'
                  '${p.overdueCount > 0 ? '  ·  ${p.overdueCount} en retard' : ''}', style: text.bodySmall),
            ],
          ),
        ),
        const Divider(),
        Container(
          color: AppColors.surface,
          child: Column(children: [
            InfoRow('Responsable', p.managerName),
            InfoRow('Début', formatDate(p.startDate)),
            InfoRow('Fin prévue', formatDate(p.endDate)),
          ]),
        ),
        const Divider(),
        SectionHeader(_isManager ? 'Tâches (${p.tasks.length})' : 'Mes tâches dans ce projet',
            actionLabel: _canEdit ? 'Nouvelle tâche' : null,
            onAction: () => _push(TaskFormScreen(projectId: p.id))),
        Panel(
          child: p.tasks.isEmpty
              ? EmptyView(
                  icon: Icons.checklist,
                  title: 'Aucune tâche',
                  message: _canEdit ? 'Ajoutez une tâche et attribuez-la à un membre.' : '',
                  compact: true)
              : DividedColumn(children: [
                  for (final t in p.tasks)
                    TaskRow(
                      task: t,
                      showProject: false,
                      showAssignee: _isManager,
                      onTap: () => _push(TaskDetailScreen(taskId: t.id)),
                    ),
                ]),
        ),
        SectionHeader('Membres (${p.members.length})', actionLabel: _canEdit ? 'Ajouter' : null, onAction: _addMember),
        Panel(
          child: p.members.isEmpty
              ? const EmptyView(icon: Icons.group_outlined, title: 'Aucun membre', compact: true)
              : DividedColumn(children: [
                  for (final m in p.members)
                    ListTile(
                      leading: InitialsAvatar(m.initials, muted: m.status != 'active'),
                      title: Text(m.fullName, style: text.titleSmall),
                      subtitle: Text('${m.jobTitle}  ·  ${m.openTasks} tâche(s) ouverte(s)'),
                      trailing: _canEdit
                          ? IconButton(
                              tooltip: 'Retirer du projet',
                              icon: const Icon(Icons.person_remove_outlined, size: 20),
                              onPressed: () => _removeMember(m),
                            )
                          : null,
                    ),
                ]),
        ),
        const SectionHeader('Activité du projet'),
        Panel(
          child: p.activity.isEmpty
              ? const EmptyView(icon: Icons.history, title: 'Aucune activité', compact: true)
              : DividedColumn(children: [for (final a in p.activity) ActivityTile(a, showProject: false)]),
        ),
      ],
    );
  }
}
