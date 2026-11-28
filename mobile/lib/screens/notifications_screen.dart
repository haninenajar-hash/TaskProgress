import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';
import 'project_detail_screen.dart';
import 'task_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  /// true quand l'écran est ouvert par-dessus (manager), false dans l'onglet de l'employé.
  final bool standalone;
  final VoidCallback? onChanged;
  const NotificationsScreen({super.key, this.standalone = false, this.onChanged});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _items;
  int _unread = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items == null;
      _error = null;
    });
    try {
      final (items, unread) = await ApiService.notifications();
      if (mounted) {
        setState(() {
          _items = items;
          _unread = unread;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(AppNotification n) async {
    if (!n.isRead) {
      try {
        await ApiService.markRead(n.id);
        widget.onChanged?.call();
      } on ApiException {
        // La lecture de la notification n'empêche pas d'ouvrir l'élément.
      }
    }
    if (!mounted) return;
    if (n.taskId != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: n.taskId!)));
    } else if (n.projectId != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: n.projectId!)));
    }
    _load();
  }

  Future<void> _readAll() async {
    try {
      await ApiService.markAllRead();
      widget.onChanged?.call();
      _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (_unread > 0) TextButton(onPressed: _readAll, child: const Text('Tout marquer comme lu')),
          const SizedBox(width: 4),
        ],
      ),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.only(top: 12, bottom: 24),
                    children: [
                      if (_items!.isEmpty)
                        const EmptyView(
                          icon: Icons.notifications_none,
                          title: 'Aucune notification',
                          message: 'Attributions, échéances et décisions sur vos livrables apparaîtront ici.',
                        )
                      else ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Text(_unread == 0 ? 'Tout est lu' : '$_unread non lue(s)',
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                        Panel(child: DividedColumn(children: [for (final n in _items!) _tile(n)])),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _tile(AppNotification n) {
    final urgent = n.type == 'deadline_overdue' || n.type == 'deliverable_rejected' || n.type == 'correction_requested';
    return InkWell(
      onTap: () => _open(n),
      child: Container(
        color: n.isRead ? null : AppColors.accentSoft.withValues(alpha: 0.45),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(notificationIcon(n.type), size: 20, color: urgent ? AppColors.danger : AppColors.inkSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(n.title,
                            style: TextStyle(fontSize: 14, fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w600)),
                      ),
                      Text(timeAgo(n.createdAt), style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(n.message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSecondary)),
                ],
              ),
            ),
            if (!n.isRead) ...[
              const SizedBox(width: 10),
              Container(
                margin: const EdgeInsets.only(top: 6),
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
