import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import 'deliverables_screen.dart';
import 'employee_dashboard_screen.dart';
import 'employees_screen.dart';
import 'manager_dashboard_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'projects_screen.dart';
import 'tasks_screen.dart';

/// Navigation principale. Les onglets dépendent du rôle de l'utilisateur connecté ;
/// les droits eux-mêmes sont vérifiés par l'API.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  int _unread = 0;

  bool get _isManager => SessionService.currentUser?.isManager ?? false;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    try {
      final count = await ApiService.unreadCount();
      if (mounted) setState(() => _unread = count);
    } on ApiException {
      // Le compteur n'est pas bloquant : il sera actualisé au prochain changement d'onglet.
    }
  }

  void _select(int index) {
    setState(() => _index = index);
    _refreshUnread();
  }

  Widget _page() {
    if (_isManager) {
      return switch (_index) {
        0 => ManagerDashboardScreen(onOpenTab: _select),
        1 => const ProjectsScreen(),
        2 => const TasksScreen(),
        3 => const DeliverablesScreen(),
        _ => const EmployeesScreen(),
      };
    }
    return switch (_index) {
      0 => EmployeeDashboardScreen(onOpenTab: _select),
      1 => const ProjectsScreen(),
      2 => const TasksScreen(),
      3 => NotificationsScreen(onChanged: _refreshUnread),
      _ => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final badge = Badge(
      isLabelVisible: _unread > 0,
      label: Text('$_unread'),
      backgroundColor: AppColors.danger,
      child: const Icon(Icons.notifications_none),
    );
    final destinations = _isManager
        ? const [
            NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), label: 'Tableau de bord'),
            NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Projets'),
            NavigationDestination(icon: Icon(Icons.checklist), label: 'Tâches'),
            NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'Validation'),
            NavigationDestination(icon: Icon(Icons.group_outlined), label: 'Équipe'),
          ]
        : [
            const NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), label: 'Tableau de bord'),
            const NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Projets'),
            const NavigationDestination(icon: Icon(Icons.checklist), label: 'Mes tâches'),
            NavigationDestination(icon: badge, label: 'Notifications'),
            const NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profil'),
          ];
    return Scaffold(
      body: _page(),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: destinations,
        ),
      ),
    );
  }
}
