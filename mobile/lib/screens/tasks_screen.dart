import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../utils/labels.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/notification_bell.dart';
import '../widgets/rows.dart';
import '../widgets/states.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

/// Liste des tâches : toutes celles des projets du manager, ou celles attribuées à l'employé.
class TasksScreen extends StatefulWidget {
  final String initialFilter;
  const TasksScreen({super.key, this.initialFilter = 'all'});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late String _filter = widget.initialFilter;
  final _search = TextEditingController();
  List<Task>? _tasks;
  bool _loading = true;
  String? _error;

  bool get _isManager => SessionService.currentUser?.isManager ?? false;

  static final _filters = [
    ('all', 'Toutes'),
    for (final s in taskStatuses) (s, taskStatusLabel(s)),
    ('overdue', 'En retard'),
  ];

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
      final tasks = await ApiService.tasks(
        status: taskStatuses.contains(_filter) ? _filter : null,
        overdue: _filter == 'overdue',
        search: _search.text.trim(),
      );
      if (mounted) setState(() => _tasks = tasks);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isManager ? 'Tâches' : 'Mes tâches'),
        actions: [
          if (_isManager) ...[
            IconButton(tooltip: 'Nouvelle tâche', icon: const Icon(Icons.add), onPressed: () => _open(const TaskFormScreen())),
            const NotificationBell(),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Rechercher une tâche',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 4),
          FilterBar(
            filters: _filters,
            selected: _filter,
            onChanged: (value) {
              setState(() => _filter = value);
              _load();
            },
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _tasks == null) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final tasks = _tasks!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 24),
        children: [
          if (tasks.isEmpty)
            EmptyView(
              icon: Icons.checklist,
              title: 'Aucune tâche',
              message: _filter == 'all' && _search.text.isEmpty
                  ? (_isManager ? 'Créez une tâche depuis un projet ou avec le bouton +.' : 'Aucune tâche ne vous est attribuée.')
                  : 'Aucune tâche ne correspond à ce filtre.',
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text('${tasks.length} tâche(s)', style: Theme.of(context).textTheme.bodySmall),
            ),
            Panel(
              child: DividedColumn(children: [
                for (final t in tasks)
                  TaskRow(task: t, showAssignee: _isManager, onTap: () => _open(TaskDetailScreen(taskId: t.id))),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}
