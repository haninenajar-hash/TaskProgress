import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';

/// Rôles, autorisations associées et attribution des rôles aux comptes.
class RolesScreen extends StatefulWidget {
  const RolesScreen({super.key});

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  List<Role>? _roles;
  List<AppUser> _users = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _roles == null;
      _error = null;
    });
    try {
      final roles = await ApiService.roles();
      final users = await ApiService.users(status: 'active');
      if (mounted) {
        setState(() {
          _roles = roles;
          _users = users;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeRole(AppUser user) async {
    final newRole = user.isManager ? 'employee' : 'manager';
    final ok = await confirmAction(
      context,
      title: 'Changer le rôle',
      message: '${user.fullName} deviendra ${newRole == 'manager' ? 'Manager' : 'Employé'}. '
          'Ses autorisations seront modifiées immédiatement.',
      confirmLabel: 'Changer',
    );
    if (!ok) return;
    try {
      await ApiService.updateUser(user.id, {'role': newRole});
      if (!mounted) return;
      showMessage(context, 'Rôle de ${user.fullName} modifié.');
      _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rôles et autorisations')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Text(
                          'Les autorisations sont vérifiées par le serveur à chaque requête : '
                          'masquer ou afficher un bouton ne donne aucun droit supplémentaire.',
                          style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
                        ),
                      ),
                      for (final role in _roles!) ..._roleSection(role),
                    ],
                  ),
                ),
    );
  }

  List<Widget> _roleSection(Role role) {
    final members = _users.where((u) => u.role == role.code).toList();
    final selfId = SessionService.currentUser?.id;
    return [
      SectionHeader('${role.label} · ${role.usersCount} compte(s)'),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(role.description, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 10),
                  for (final permission in role.permissions)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check, size: 16, color: AppColors.accent),
                          const SizedBox(width: 8),
                          Expanded(child: Text(permission, style: Theme.of(context).textTheme.bodySmall)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            if (members.isEmpty)
              const EmptyView(icon: Icons.person_off_outlined, title: 'Aucun compte actif', compact: true)
            else
              DividedColumn(children: [
                for (final u in members)
                  ListTile(
                    leading: InitialsAvatar(u.initials, size: 30),
                    title: Text(u.fullName),
                    subtitle: Text(u.email),
                    trailing: u.id == selfId
                        ? Text('Vous', style: Theme.of(context).textTheme.bodySmall)
                        : TextButton(
                            onPressed: () => _changeRole(u),
                            child: Text(u.isManager ? 'Passer employé' : 'Passer manager'),
                          ),
                  ),
              ]),
          ],
        ),
      ),
    ];
  }
}
