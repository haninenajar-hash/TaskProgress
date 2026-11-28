import 'package:flutter/material.dart';

import '../config.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';
import 'login_screen.dart';

/// Paramètres : adresse du serveur, mot de passe, préférence de connexion.
/// Accessible aussi avant la connexion (réglage du serveur uniquement).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _url = TextEditingController(text: SessionService.apiUrl);
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _passwordForm = GlobalKey<FormState>();
  bool _testing = false;
  bool? _serverOk;
  bool _changingPassword = false;
  bool _rememberEmail = false;

  bool get _loggedIn => SessionService.token != null;

  @override
  void initState() {
    super.initState();
    SessionService.rememberedEmail().then((value) {
      if (mounted) setState(() => _rememberEmail = value.$1);
    });
  }

  String _normalizedUrl() {
    var url = _url.text.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Future<void> _testServer() async {
    final url = _normalizedUrl();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      showMessage(context, "L'adresse doit commencer par http:// ou https://", error: true);
      return;
    }
    setState(() {
      _testing = true;
      _serverOk = null;
    });
    final ok = await ApiService.health(url);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _serverOk = ok;
    });
    if (ok) {
      await SessionService.setApiUrl(url);
      if (mounted) showMessage(context, 'Serveur joignable. Adresse enregistrée.');
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordForm.currentState!.validate()) return;
    setState(() => _changingPassword = true);
    try {
      await ApiService.changePassword(_current.text, _new.text);
      if (!mounted) return;
      _current.clear();
      _new.clear();
      _confirm.clear();
      showMessage(context, 'Mot de passe modifié. Vos autres sessions ont été fermées.');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.fieldErrors['current_password'] ?? e.fieldErrors['new_password'] ?? e.message, error: true);
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true)
        .pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  void dispose() {
    for (final c in [_url, _current, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SectionHeader('Serveur'),
          Panel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: "Adresse de l'API"),
                ),
                const SizedBox(height: 8),
                Text('Émulateur Android : ${AppConfig.defaultApiUrl}\n'
                    'Téléphone réel : http://<adresse IP du PC>:8000/api', style: text.bodySmall),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_serverOk != null)
                      Expanded(
                        child: Row(children: [
                          Icon(_serverOk! ? Icons.check_circle_outline : Icons.error_outline,
                              size: 18, color: _serverOk! ? AppColors.done : AppColors.danger),
                          const SizedBox(width: 6),
                          Text(_serverOk! ? 'Connecté' : 'Serveur injoignable',
                              style: TextStyle(color: _serverOk! ? AppColors.done : AppColors.danger, fontSize: 13)),
                        ]),
                      )
                    else
                      const Spacer(),
                    OutlinedButton(
                      onPressed: _testing ? null : _testServer,
                      child: _testing
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Tester et enregistrer'),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => setState(() => _url.text = AppConfig.defaultApiUrl),
                  child: const Text('Rétablir l\'adresse par défaut'),
                ),
              ],
            ),
          ),
          const SectionHeader('Connexion'),
          Panel(
            child: SwitchListTile(
              value: _rememberEmail,
              title: const Text('Se souvenir de mon e-mail'),
              subtitle: const Text('Préremplit l\'adresse sur l\'écran de connexion. Le mot de passe n\'est jamais enregistré.'),
              onChanged: (v) async {
                await SessionService.setRememberedEmail(v, SessionService.currentUser?.email ?? '');
                setState(() => _rememberEmail = v);
              },
            ),
          ),
          if (_loggedIn) ...[
            const SectionHeader('Mot de passe'),
            Panel(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _passwordForm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _current,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
                      validator: (v) => (v ?? '').isEmpty ? 'Champ obligatoire.' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _new,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'Nouveau mot de passe', helperText: '8 caractères minimum, dont une lettre et un chiffre.'),
                      validator: (v) {
                        final value = v ?? '';
                        if (value.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(value) || !RegExp(r'\d').hasMatch(value)) {
                          return '8 caractères minimum, dont une lettre et un chiffre.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Confirmer le nouveau mot de passe'),
                      validator: (v) => v != _new.text ? 'Les mots de passe ne correspondent pas.' : null,
                    ),
                    const SizedBox(height: 16),
                    SubmitButton(label: 'Modifier le mot de passe', loading: _changingPassword, onPressed: _changePassword),
                  ],
                ),
              ),
            ),
          ],
          const SectionHeader('À propos'),
          Panel(
            child: Column(children: [
              const InfoRow('Application', 'TaskProgress ${AppConfig.appVersion}'),
              InfoRow('Serveur', SessionService.apiUrl),
              if (SessionService.currentUser != null) InfoRow('Compte', SessionService.currentUser!.email),
            ]),
          ),
          if (_loggedIn)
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
      ),
    );
  }
}
