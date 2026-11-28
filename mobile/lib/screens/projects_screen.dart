import 'package:flutter/material.dart';

import '../models/project.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/notification_bell.dart';
import '../widgets/rows.dart';
import '../widgets/states.dart';
import 'project_detail_screen.dart';
import 'project_form_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String _filter = 'current';
  List<Project>? _projects;
  bool _loading = true;
  String? _error;

  bool get _isManager => SessionService.currentUser?.isManager ?? false;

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
      final projects = await ApiService.projects(status: _filter);
      if (mounted) setState(() => _projects = projects);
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Projets'),
        actions: [
          if (_isManager) ...[
            IconButton(
              tooltip: 'Nouveau projet',
              icon: const Icon(Icons.add),
              onPressed: () => _open(const ProjectFormScreen()),
            ),
            const NotificationBell(),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentPicker<String>(
              options: const [('current', 'En cours'), ('archived', 'Archivés')],
              selected: _filter,
              onChanged: (value) {
                setState(() => _filter = value);
                _load();
              },
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _projects == null) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final projects = _projects!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          if (projects.isEmpty)
            EmptyView(
              icon: Icons.folder_open_outlined,
              title: _filter == 'archived' ? 'Aucun projet archivé' : 'Aucun projet en cours',
              message: _isManager
                  ? (_filter == 'archived' ? '' : 'Créez un projet avec le bouton +.')
                  : 'Vous verrez ici les projets auxquels votre manager vous ajoute.',
            )
          else
            Panel(
              child: DividedColumn(children: [
                for (final p in projects) ProjectRow(project: p, onTap: () => _open(ProjectDetailScreen(projectId: p.id))),
              ]),
            ),
        ],
      ),
    );
  }
}
