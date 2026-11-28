import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_service.dart';
import 'services/session_service.dart';
import 'theme/app_theme.dart';

/// Clé du navigateur : permet de revenir à la connexion si la session expire.
final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  ApiService.onUnauthorized = _onSessionExpired;
  runApp(const TaskProgressApp());
}

bool _redirecting = false;

Future<void> _onSessionExpired() async {
  if (_redirecting) return;
  _redirecting = true;
  await SessionService.clear();
  navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen(message: 'Votre session a expiré. Veuillez vous reconnecter.')),
    (_) => false,
  );
  _redirecting = false;
}

class TaskProgressApp extends StatelessWidget {
  const TaskProgressApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'TaskProgress',
      theme: AppTheme.light(),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}
