import 'package:flutter/material.dart';

import '../screens/notifications_screen.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Icône de notifications (barre du haut du manager) avec le nombre de non-lues.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final count = await ApiService.unreadCount();
      if (mounted) setState(() => _unread = count);
    } on ApiException {
      // Compteur non bloquant.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Libellé explicite pour les lecteurs d'écran (sinon seul le chiffre du badge est annoncé).
    return Semantics(
      button: true,
      label: _unread > 0 ? 'Notifications, $_unread non lues' : 'Notifications',
      excludeSemantics: true,
      child: _button(context),
    );
  }

  Widget _button(BuildContext context) {
    return IconButton(
      tooltip: 'Notifications',
      icon: Badge(
        isLabelVisible: _unread > 0,
        label: Text('$_unread'),
        backgroundColor: AppColors.danger,
        child: const Icon(Icons.notifications_none),
      ),
      onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen(standalone: true)));
        _load();
      },
    );
  }
}
