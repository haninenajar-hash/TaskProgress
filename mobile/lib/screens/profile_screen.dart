import 'package:flutter/material.dart';

import '../models/activity.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/charts.dart';
import '../widgets/layout.dart';
import '../widgets/rows.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

/// Profil : informations du compte, statistiques personnelles et historique d'activité.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AppUser? _user = SessionService.currentUser;
  Map<String, dynamic>? _counts;
  List<Activity> _activity = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _counts == null;
      _error = null;
    });
    try {
      final user = await ApiService.me();
      final dashboard = await ApiService.dashboard();
      final activity = await ApiService.activity(limit: 10);
      await SessionService.updateUser(user);
      if (mounted) {
        setState(() {
          _user = user;
          _counts = dashboard['counts'] as Map<String, dynamic>;
          _activity = activity;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    final ok = await confirmAction(context, title: 'Se déconnecter', message: 'Votre session sera fermée sur cet appareil.',
        confirmLabel: 'Se déconnecter');
    if (!ok) return;
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true)
        .pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Paramètres',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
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
    final u = _user!;
    final c = _counts!;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              InitialsAvatar(u.initials, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.fullName, style: text.titleLarge),
                    const SizedBox(height: 2),
                    Text(u.email, style: text.bodySmall),
                    const SizedBox(height: 8),
                    Tag(label: u.roleLabel, color: u.isManager ? AppColors.accent : AppColors.inProgress),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Container(
          color: AppColors.surface,
          child: Column(children: [
            InfoRow('Fonction', u.jobTitle.isEmpty ? '—' : u.jobTitle),
            InfoRow('Département', u.department.isEmpty ? '—' : u.department),
            InfoRow('Membre depuis', formatDate(u.createdAt)),
            InfoRow('Dernière connexion', formatDateTime(u.lastLoginAt)),
          ]),
        ),
        const Divider(),
        const SectionHeader('Statistiques'),
        if (u.isManager)
          StatGrid(items: [
            StatItem(label: 'Projets actifs', value: '${asInt(c['active_projects'])}'),
            StatItem(label: 'Tâches suivies', value: '${asInt(c['total_tasks'])}'),
            StatItem(label: 'Terminées', value: '${asInt(c['done'])}'),
            StatItem(label: 'Avancement global', value: '${asInt(c['global_progress'])} %'),
          ])
        else
          StatGrid(items: [
            StatItem(label: 'Tâches attribuées', value: '${asInt(c['assigned'])}'),
            StatItem(label: 'Terminées', value: '${asInt(c['done'])}'),
            StatItem(label: 'En retard', value: '${asInt(c['overdue'])}',
                color: asInt(c['overdue']) > 0 ? AppColors.danger : null),
            StatItem(label: 'Avancement moyen', value: '${asInt(c['progress_rate'])} %'),
          ]),
        SectionHeader('Historique d\'activité', actionLabel: 'Tout voir', onAction: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityHistoryScreen()));
        }),
        Panel(
          child: _activity.isEmpty
              ? const EmptyView(icon: Icons.history, title: 'Aucune activité', compact: true)
              : DividedColumn(children: [for (final a in _activity) ActivityTile(a)]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: OutlinedButton.icon(
            onPressed: _logout,
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Se déconnecter'),
          ),
        ),
      ],
    );
  }
}

/// Historique complet (100 dernières actions).
class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  List<Activity>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final items = await ApiService.activity(limit: 100);
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique d\'activité')),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : _items == null
              ? const LoadingView()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    children: [
                      if (_items!.isEmpty)
                        const EmptyView(icon: Icons.history, title: 'Aucune activité enregistrée')
                      else
                        Panel(child: DividedColumn(children: [for (final a in _items!) ActivityTile(a)])),
                    ],
                  ),
                ),
    );
  }
}
