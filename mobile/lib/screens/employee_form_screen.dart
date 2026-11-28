import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import '../widgets/charts.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';

/// Création d'un compte ou fiche d'un utilisateur (charge de travail + modification).
class EmployeeFormScreen extends StatefulWidget {
  final int? userId;
  const EmployeeFormScreen({super.key, this.userId});

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _jobTitle = TextEditingController();
  final _department = TextEditingController();
  final _password = TextEditingController();
  String _role = 'employee';
  bool _active = true;
  Map<String, dynamic>? _details;
  Map<String, String> _fieldErrors = {};
  bool _loading = false;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.userId != null;
  bool get _isSelf => widget.userId == SessionService.currentUser?.id;

  @override
  void initState() {
    super.initState();
    if (_editing) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.user(widget.userId!);
      final user = AppUser.fromJson(data);
      _firstName.text = user.firstName;
      _lastName.text = user.lastName;
      _email.text = user.email;
      _jobTitle.text = user.jobTitle;
      _department.text = user.department;
      _role = user.role;
      _active = user.isActive;
      if (mounted) setState(() => _details = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _fieldErrors = {};
    });
    final body = <String, dynamic>{
      'first_name': _firstName.text.trim(),
      'last_name': _lastName.text.trim(),
      'email': _email.text.trim(),
      'job_title': _jobTitle.text.trim(),
      'department': _department.text.trim(),
      'role': _role,
      if (_editing) 'status': _active ? 'active' : 'inactive',
      if (_password.text.isNotEmpty) 'password': _password.text,
    };
    try {
      if (_editing) {
        await ApiService.updateUser(widget.userId!, body);
      } else {
        await ApiService.createUser(body);
      }
      if (!mounted) return;
      showMessage(context, _editing ? 'Compte mis à jour.' : 'Compte créé.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _fieldErrors = e.fieldErrors);
      showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _email, _jobTitle, _department, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Fiche utilisateur' : 'Nouveau compte')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : Form(key: _formKey, child: ListView(padding: const EdgeInsets.only(bottom: 24), children: _children())),
    );
  }

  List<Widget> _children() {
    final workload = _details?['workload'] as Map<String, dynamic>?;
    final projects = (_details?['projects'] as List?) ?? [];
    return [
      if (workload != null && _role == 'employee') ...[
        const SectionHeader('Charge de travail'),
        StatGrid(columns: 4, items: [
          StatItem(label: 'Ouvertes', value: '${asInt(workload['open'])}'),
          StatItem(label: 'En retard', value: '${asInt(workload['overdue'])}',
              color: asInt(workload['overdue']) > 0 ? AppColors.danger : null),
          StatItem(label: 'Terminées', value: '${asInt(workload['done'])}'),
          StatItem(label: 'Avancement', value: '${asInt(workload['progress'])}%'),
        ]),
        if (projects.isNotEmpty) ...[
          const SectionHeader('Projets'),
          Panel(
            child: DividedColumn(children: [
              for (final p in projects)
                ListTile(
                  dense: true,
                  title: Text(p['name'].toString()),
                  trailing: Text(projectStatusLabel(p['status'].toString()), style: Theme.of(context).textTheme.bodySmall),
                ),
            ]),
          ),
        ],
      ],
      const SectionHeader('Informations'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            Row(children: [
              Expanded(child: _field(_firstName, 'Prénom *', 'first_name', required: true)),
              const SizedBox(width: 12),
              Expanded(child: _field(_lastName, 'Nom *', 'last_name', required: true)),
            ]),
            const SizedBox(height: 14),
            _field(_email, 'E-mail professionnel *', 'email', required: true, keyboard: TextInputType.emailAddress,
                validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : 'Adresse e-mail invalide.'),
            const SizedBox(height: 14),
            _field(_jobTitle, 'Fonction', 'job_title'),
            const SizedBox(height: 14),
            _field(_department, 'Département', 'department'),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: InputDecoration(
                labelText: 'Rôle',
                helperText: _isSelf ? 'Vous ne pouvez pas modifier votre propre rôle.' : null,
              ),
              items: const [
                DropdownMenuItem(value: 'employee', child: Text('Employé')),
                DropdownMenuItem(value: 'manager', child: Text('Manager')),
              ],
              onChanged: _isSelf ? null : (v) => setState(() => _role = v ?? 'employee'),
            ),
            if (_editing && !_isSelf) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                title: const Text('Compte actif'),
                subtitle: Text(_active ? 'L\'utilisateur peut se connecter.' : 'Connexion impossible, sessions fermées.'),
                contentPadding: EdgeInsets.zero,
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: _editing ? 'Nouveau mot de passe (facultatif)' : 'Mot de passe initial *',
                helperText: '8 caractères minimum, dont une lettre et un chiffre.',
                errorText: _fieldErrors['password'],
              ),
              validator: (v) {
                final value = v ?? '';
                if (!_editing && value.isEmpty) return 'Le mot de passe est obligatoire.';
                if (value.isNotEmpty &&
                    (value.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(value) || !RegExp(r'\d').hasMatch(value))) {
                  return '8 caractères minimum, dont une lettre et un chiffre.';
                }
                return null;
              },
            ),
            if (_details != null) ...[
              const SizedBox(height: 16),
              InfoRow('Compte créé le', formatDate(asDate(_details!['created_at']))),
              InfoRow('Dernière connexion', formatDateTime(asDate(_details!['last_login_at']))),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: SubmitButton(label: _editing ? 'Enregistrer' : 'Créer le compte', loading: _saving, onPressed: _save),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _field(TextEditingController controller, String label, String key,
      {bool required = false, TextInputType? keyboard, String? Function(String)? validator}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, errorText: _fieldErrors[key]),
      validator: (v) {
        final value = v ?? '';
        if (required && value.trim().isEmpty) return 'Champ obligatoire.';
        return validator?.call(value);
      },
    );
  }
}
