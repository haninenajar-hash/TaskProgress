import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/layout.dart';
import '../widgets/notification_bell.dart';
import '../widgets/states.dart';
import 'employee_form_screen.dart';
import 'profile_screen.dart';
import 'project_detail_screen.dart';
import 'task_detail_screen.dart';
import 'tasks_screen.dart';

class ManagerDashboardScreen extends StatefulWidget {
  final ValueChanged<int> onOpenTab;
  const ManagerDashboardScreen({super.key, required this.onOpenTab});

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final data = await ApiService.dashboard();
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_data == null) {
        setState(() => _error = e.message);
      } else {
        showMessage(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
          const NotificationBell(),
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => _push(const ProfileScreen()),
          ),
          const SizedBox(width: 4),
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
    final counts = _data!['counts'] as Map<String, dynamic>;
    final byStatus = (_data!['by_status'] as Map<String, dynamic>).map((k, v) => MapEntry(k, asInt(v)));
    final projects = _data!['projects'] as List;
    final workload = _data!['workload'] as List;
    final overdueTasks = _data!['overdue_tasks'] as List;
    final maxOpen = workload.fold<int>(1, (m, w) => asInt(w['open_tasks']) > m ? asInt(w['open_tasks']) : m);
    final overdue = asInt(counts['overdue']);
    final toReview = asInt(counts['pending_deliverables']);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour, ${SessionService.currentUser!.firstName}', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text('Vue d\'ensemble de vos projets en cours', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        StatGrid(columns: 3, items: [
          StatItem(label: 'Projets actifs', value: '${asInt(counts['active_projects'])}', onTap: () => widget.onOpenTab(1)),
          StatItem(label: 'Tâches', value: '${asInt(counts['total_tasks'])}', onTap: () => widget.onOpenTab(2)),
          StatItem(label: 'Terminées', value: '${asInt(counts['done'])}', color: AppColors.done,
              onTap: () => _push(const TasksScreen(initialFilter: 'done'))),
          StatItem(label: 'En cours', value: '${asInt(counts['in_progress'])}',
              onTap: () => _push(const TasksScreen(initialFilter: 'in_progress'))),
          StatItem(label: 'En retard', value: '$overdue', color: overdue > 0 ? AppColors.danger : null,
              onTap: () => _push(const TasksScreen(initialFilter: 'overdue'))),
          StatItem(label: 'À valider', value: '$toReview', color: toReview > 0 ? AppColors.pendingReview : null,
              onTap: () => widget.onOpenTab(3)),
        ]),
        const SectionHeader('Avancement global'),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProgressLine(asInt(counts['global_progress'])),
              const SizedBox(height: 8),
              Text('Moyenne de l\'avancement de toutes les tâches des projets non archivés.',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SectionHeader('Répartition des tâches par statut'),
        Panel(child: StatusDistribution(counts: byStatus)),
        SectionHeader('Avancement par projet', actionLabel: 'Projets', onAction: () => widget.onOpenTab(1)),
        Panel(
          child: projects.isEmpty
              ? const EmptyView(icon: Icons.folder_off_outlined, title: 'Aucun projet en cours', compact: true)
              : DividedColumn(children: [
                  for (final p in projects)
                    MeterRow(
                      title: p['name'].toString(),
                      subtitle: '${asInt(p['done'])}/${asInt(p['tasks'])} tâches terminées'
                          '${asInt(p['overdue']) > 0 ? '  ·  ${asInt(p['overdue'])} en retard' : ''}'
                          '  ·  fin ${formatDate(asDate(p['end_date']))}',
                      ratio: asInt(p['progress']) / 100,
                      trailing: '${asInt(p['progress'])} %',
                      color: asInt(p['overdue']) > 0 ? AppColors.pendingReview : AppColors.accent,
                      onTap: () => _push(ProjectDetailScreen(projectId: asInt(p['id']))),
                    ),
                ]),
        ),
        const SectionHeader('Charge de travail par employé'),
        Panel(
          child: workload.isEmpty
              ? const EmptyView(icon: Icons.group_off_outlined, title: 'Aucune tâche attribuée', compact: true)
              : DividedColumn(children: [
                  for (final w in workload)
                    MeterRow(
                      title: w['name'].toString(),
                      subtitle: '${w['job_title']}  ·  ${asInt(w['done'])} terminée(s)'
                          '${asInt(w['overdue']) > 0 ? '  ·  ${asInt(w['overdue'])} en retard' : ''}',
                      ratio: asInt(w['open_tasks']) / maxOpen,
                      trailing: '${asInt(w['open_tasks'])} ouverte(s)',
                      color: asInt(w['overdue']) > 0 ? AppColors.danger : AppColors.inProgress,
                      onTap: () => _push(EmployeeFormScreen(userId: asInt(w['id']))),
                    ),
                ]),
        ),
        const SectionHeader('Tâches en retard'),
        Panel(
          child: overdueTasks.isEmpty
              ? const EmptyView(icon: Icons.verified_outlined, title: 'Aucune tâche en retard', compact: true)
              : DividedColumn(children: [
                  for (final t in overdueTasks)
                    ListTile(
                      title: Text(t['title'].toString(), style: Theme.of(context).textTheme.titleSmall),
                      subtitle: Text('${t['project_name']}  ·  ${t['assignee_name'] ?? 'Non attribuée'}  ·  ${asInt(t['progress'])} %'),
                      trailing: Text('+${asInt(t['days_late'])} j',
                          style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                      onTap: () => _push(TaskDetailScreen(taskId: asInt(t['id']))),
                    ),
                ]),
        ),
      ],
    );
  }
}
