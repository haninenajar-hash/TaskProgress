import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';
import '../widgets/tags.dart';
import 'employee_form_screen.dart';
import 'roles_screen.dart';

/// Gestion de l'équipe (manager) : comptes, fonctions, départements et charge de travail.
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  String _filter = 'all';
  final _search = TextEditingController();
  List<AppUser>? _users;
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
      final users = await ApiService.users(
        role: _filter == 'employee' || _filter == 'manager' ? _filter : null,
        status: _filter == 'inactive' ? 'inactive' : null,
        search: _search.text.trim(),
      );
      if (mounted) setState(() => _users = users);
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
        title: const Text('Équipe'),
        actions: [
          IconButton(tooltip: 'Rôles et autorisations', icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => _open(const RolesScreen())),
          IconButton(tooltip: 'Nouveau compte', icon: const Icon(Icons.person_add_alt), onPressed: () => _open(const EmployeeFormScreen())),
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
              decoration: const InputDecoration(hintText: 'Nom, e-mail ou département', prefixIcon: Icon(Icons.search, size: 20)),
            ),
          ),
          FilterBar(
            filters: const [('all', 'Tous'), ('employee', 'Employés'), ('manager', 'Managers'), ('inactive', 'Désactivés')],
            selected: _filter,
            onChanged: (v) {
              setState(() => _filter = v);
              _load();
            },
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _users == null) return const LoadingView();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final users = _users!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.only(top: 6, bottom: 24),
        children: [
          if (users.isEmpty)
            const EmptyView(icon: Icons.group_outlined, title: 'Aucun compte', message: 'Aucun compte ne correspond à la recherche.')
          else
            Panel(
              child: DividedColumn(children: [
                for (final u in users)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: InitialsAvatar(u.initials, muted: !u.isActive),
                    title: Text(u.fullName, style: Theme.of(context).textTheme.titleSmall),
                    subtitle: Text('${u.jobTitle}  ·  ${u.department}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Tag(
                          label: u.isActive ? u.roleLabel : 'Désactivé',
                          color: !u.isActive ? AppColors.inkTertiary : (u.isManager ? AppColors.accent : AppColors.inProgress),
                        ),
                        if (u.isActive && !u.isManager) ...[
                          const SizedBox(height: 4),
                          Text('${u.openTasks} ouverte(s)${u.overdueTasks > 0 ? ' · ${u.overdueTasks} retard' : ''}',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  color: u.overdueTasks > 0 ? AppColors.danger : AppColors.inkSecondary)),
                        ],
                      ],
                    ),
                    onTap: () => _open(EmployeeFormScreen(userId: u.id)),
                  ),
              ]),
            ),
        ],
      ),
    );
  }
}
