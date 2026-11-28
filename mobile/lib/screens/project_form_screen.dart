import 'package:flutter/material.dart';

import '../models/project.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';

/// Création (avec choix des membres) ou modification d'un projet.
class ProjectFormScreen extends StatefulWidget {
  final Project? project;
  const ProjectFormScreen({super.key, this.project});

  @override
  State<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends State<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  DateTime? _start;
  DateTime? _end;
  String _status = 'active';
  List<AppUser> _employees = [];
  final Set<int> _members = {};
  Map<String, String> _fieldErrors = {};
  bool _saving = false;
  bool _loadingEmployees = false;

  bool get _editing => widget.project != null;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _name = TextEditingController(text: p?.name ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _start = p?.startDate ?? DateTime.now();
    _end = p?.endDate;
    _status = p?.status ?? 'active';
    if (!_editing) _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() => _loadingEmployees = true);
    try {
      final employees = await ApiService.users(role: 'employee', status: 'active');
      if (mounted) setState(() => _employees = employees);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loadingEmployees = false);
    }
  }

  Future<void> _save() async {
    final errors = <String, String>{};
    if (_start == null) errors['start_date'] = 'La date de début est obligatoire.';
    if (_end == null) errors['end_date'] = 'La date de fin est obligatoire.';
    if (_start != null && _end != null && _end!.isBefore(_start!)) {
      errors['end_date'] = 'La fin doit être postérieure au début.';
    }
    setState(() => _fieldErrors = errors);
    if (!_formKey.currentState!.validate() || errors.isNotEmpty) return;

    setState(() => _saving = true);
    final body = {
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'start_date': toApiDate(_start!),
      'end_date': toApiDate(_end!),
      'status': _status,
      if (!_editing) 'member_ids': _members.toList(),
    };
    try {
      if (_editing) {
        await ApiService.updateProject(widget.project!.id, body);
      } else {
        await ApiService.createProject(body);
      }
      if (!mounted) return;
      showMessage(context, _editing ? 'Projet modifié.' : 'Projet créé.');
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
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Modifier le projet' : 'Nouveau projet')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: 'Nom du projet *', errorText: _fieldErrors['name']),
              validator: (v) => (v ?? '').trim().length < 3 ? 'Au moins 3 caractères.' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DateField(
                    label: 'Début *',
                    value: _start,
                    errorText: _fieldErrors['start_date'],
                    onChanged: (d) => setState(() => _start = d),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DateField(
                    label: 'Fin prévue *',
                    value: _end,
                    errorText: _fieldErrors['end_date'],
                    onChanged: (d) => setState(() => _end = d),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Statut'),
              items: [for (final s in projectStatuses) DropdownMenuItem(value: s, child: Text(projectStatusLabel(s)))],
              onChanged: (v) => setState(() => _status = v ?? 'active'),
            ),
            if (!_editing) ...[
              const SizedBox(height: 8),
              const SectionHeader('Membres du projet'),
              if (_loadingEmployees)
                const Padding(padding: EdgeInsets.all(16), child: LoadingView())
              else if (_employees.isEmpty)
                const EmptyView(icon: Icons.group_outlined, title: 'Aucun employé actif', compact: true)
              else
                Panel(
                  margin: EdgeInsets.zero,
                  child: DividedColumn(children: [
                    for (final e in _employees)
                      CheckboxListTile(
                        value: _members.contains(e.id),
                        onChanged: (checked) => setState(() => checked == true ? _members.add(e.id) : _members.remove(e.id)),
                        title: Text(e.fullName),
                        subtitle: Text('${e.jobTitle}  ·  ${e.department}'),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                  ]),
                ),
            ],
            const SizedBox(height: 24),
            SubmitButton(label: _editing ? 'Enregistrer' : 'Créer le projet', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
