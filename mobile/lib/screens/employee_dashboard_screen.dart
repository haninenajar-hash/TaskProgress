import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/task.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/layout.dart';
import '../widgets/rows.dart';
import '../widgets/states.dart';
import 'profile_screen.dart';
import 'task_detail_screen.dart';
import 'tasks_screen.dart';

class EmployeeDashboardScreen extends StatefulWidget {
  final ValueChanged<int> onOpenTab;
  const EmployeeDashboardScreen({super.key, required this.onOpenTab});

  @override
  State<EmployeeDashboardScreen> createState() => _EmployeeDashboardScreenState();
}

class _EmployeeDashboardScreenState extends State<EmployeeDashboardScreen> {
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

  Future<void> _openTask(int id) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: id)));
    _load();
  }

  Future<void> _openTasks(String filter) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => TasksScreen(initialFilter: filter)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load, child: _content()),
    );
  }

  Widget _content() {
    final counts = _data!['counts'] as Map<String, dynamic>;
    final upcoming = (_data!['upcoming'] as List).map((e) => Task.fromJson(e)).toList();
    final pending = _data!['pending_deliverables'] as List;
    final activity = (_data!['activity'] as List).map((e) => Activity.fromJson(e)).toList();
    final user = SessionService.currentUser!;
    final overdue = asInt(counts['overdue']);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour, ${user.firstName}', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(_capitalize(formatLongToday(DateTime.now())), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        StatGrid(items: [
          StatItem(label: 'Tâches attribuées', value: '${asInt(counts['assigned'])}', onTap: () => _openTasks('all')),
          StatItem(label: 'En cours', value: '${asInt(counts['in_progress'])}', onTap: () => _openTasks('in_progress')),
          StatItem(label: 'Terminées', value: '${asInt(counts['done'])}', onTap: () => _openTasks('done')),
          StatItem(
              label: 'En retard',
              value: '$overdue',
              color: overdue > 0 ? AppColors.danger : null,
              onTap: () => _openTasks('overdue')),
        ]),
        const SectionHeader('Avancement personnel'),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProgressLine(asInt(counts['progress_rate'])),
              const SizedBox(height: 8),
              Text(
                '${asInt(counts['done'])} terminée(s) sur ${asInt(counts['assigned'])}  ·  '
                '${asInt(counts['pending_review'])} en attente de validation  ·  ${asInt(counts['todo'])} à faire',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        SectionHeader('Prochaines échéances', actionLabel: 'Mes tâches', onAction: () => widget.onOpenTab(2)),
        Panel(
          child: upcoming.isEmpty
              ? const EmptyView(icon: Icons.event_available_outlined, title: 'Aucune échéance à venir', compact: true)
              : DividedColumn(children: [
                  for (final task in upcoming) TaskRow(task: task, onTap: () => _openTask(task.id)),
                ]),
        ),
        const SectionHeader('Livrables en attente de validation'),
        Panel(
          child: pending.isEmpty
              ? const EmptyView(
                  icon: Icons.inventory_2_outlined,
                  title: 'Aucun livrable en attente',
                  message: 'Vos dépôts apparaîtront ici jusqu\'à la décision du manager.',
                  compact: true)
              : DividedColumn(children: [
                  for (final d in pending)
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(d['original_name'].toString(), style: Theme.of(context).textTheme.titleSmall),
                      subtitle: Text('${d['task_title']}  ·  v${d['version']}  ·  ${timeAgo(asDate(d['submitted_at']))}'),
                      onTap: () => _openTask(asInt(d['task_id'])),
                    ),
                ]),
        ),
        SectionHeader('Activité récente', actionLabel: 'Historique', onAction: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityHistoryScreen()));
        }),
        Panel(
          child: activity.isEmpty
              ? const EmptyView(icon: Icons.history, title: 'Aucune activité pour le moment', compact: true)
              : DividedColumn(children: [for (final a in activity) ActivityTile(a)]),
        ),
      ],
    );
  }

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
