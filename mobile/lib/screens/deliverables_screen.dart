import 'package:flutter/material.dart';

import '../models/deliverable.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/deliverable_tile.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/notification_bell.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';
import 'deliverable_review_screen.dart';

/// Onglet « Validation » du manager : livrables à examiner et historique des décisions.
class DeliverablesScreen extends StatefulWidget {
  const DeliverablesScreen({super.key});

  @override
  State<DeliverablesScreen> createState() => _DeliverablesScreenState();
}

class _DeliverablesScreenState extends State<DeliverablesScreen> {
  String _filter = 'submitted';
  List<Deliverable>? _items;
  bool _loading = true;
  String? _error;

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
      final items = await ApiService.deliverables(status: _filter);
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Validation des livrables'),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentPicker<String>(
              options: const [('submitted', 'À valider'), ('all', 'Tous les livrables')],
              selected: _filter,
              onChanged: (v) {
                setState(() => _filter = v);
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
    if (_loading && _items == null) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final items = _items!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          if (items.isEmpty)
            EmptyView(
              icon: Icons.inbox_outlined,
              title: _filter == 'submitted' ? 'Aucun livrable à valider' : 'Aucun livrable',
              message: 'Les livrables déposés par vos employés apparaîtront ici.',
            )
          else
            Panel(
              child: DividedColumn(children: [
                for (final d in items)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Icon(fileIcon(d.extension)),
                    title: Text(d.originalName, style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('${d.taskTitle}\n${d.uploadedByName}  ·  v${d.version}  ·  ${timeAgo(d.submittedAt)}'),
                    ),
                    isThreeLine: true,
                    trailing: DeliverableStatusTag(d.status),
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => DeliverableReviewScreen(deliverableId: d.id)));
                      _load();
                    },
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}
