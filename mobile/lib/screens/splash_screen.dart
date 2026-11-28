import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import 'home_shell.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

/// Écran de démarrage : restaure la session enregistrée et vérifie qu'elle est toujours valide.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _error = null);
    await SessionService.load();
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (SessionService.token == null) {
      _open(const LoginScreen());
      return;
    }
    try {
      final user = await ApiService.me();
      await SessionService.updateUser(user);
      if (mounted) _open(const HomeShell());
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        await SessionService.clear();
        if (mounted) _open(const LoginScreen());
      } else {
        setState(() => _error = e.message);
      }
    }
  }

  void _open(Widget page) {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandMark(size: 56),
                const SizedBox(height: 18),
                Text('TaskProgress', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text('Projets, tâches et livrables', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 36),
                if (_error == null)
                  const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                else ...[
                  Text(_error!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _start, child: const Text('Réessayer')),
                  TextButton(
                    onPressed: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                      _start();
                    },
                    child: const Text('Paramètres du serveur'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
