import 'package:flutter/material.dart';

import '../models/project.dart';
import '../models/task.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/labels.dart';
import '../widgets/form_fields.dart';
import '../widgets/states.dart';

/// Création ou modification d'une tâche par le manager.
class TaskFormScreen extends StatefulWidget {
  final int? projectId;
  final Task? task;
  const TaskFormScreen({super.key, this.projectId, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _deliverables;
  List<Project> _projects = [];
  List<ProjectMember> _members = [];
  int? _projectId;
  int? _assigneeId;
  String _priority = 'medium';
  DateTime? _start;
  DateTime? _due;
  Map<String, String> _fieldErrors = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _deliverables = TextEditingController(text: t?.expectedDeliverables ?? '');
    _projectId = t?.projectId ?? widget.projectId;
    _assigneeId = t?.assigneeId;
    _priority = t?.priority ?? 'medium';
    _start = t?.startDate ?? DateTime.now();
    _due = t?.dueDate;
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!_editing) _projects = await ApiService.projects();
      if (_projectId != null) await _loadMembers(_projectId!);
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadMembers(int projectId) async {
    final project = await ApiService.project(projectId);
    _members = project.members.where((m) => m.status == 'active').toList();
    if (_assigneeId != null && !_members.any((m) => m.id == _assigneeId)) _assigneeId = null;
  }

  Future<void> _selectProject(int? id) async {
    if (id == null) return;
    setState(() {
      _projectId = id;
      _assigneeId = null;
      _members = [];
    });
    try {
      await _loadMembers(id);
      if (mounted) setState(() {});
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  Future<void> _save() async {
    final errors = <String, String>{};
    if (_projectId == null) errors['project_id'] = 'Choisissez un projet.';
    if (_assigneeId == null) errors['assignee_id'] = 'Choisissez un employé responsable.';
    if (_start == null) errors['start_date'] = 'Date obligatoire.';
    if (_due == null) errors['due_date'] = 'Date obligatoire.';
    if (_start != null && _due != null && _due!.isBefore(_start!)) errors['due_date'] = "L'échéance précède le début.";
    setState(() => _fieldErrors = errors);
    if (!_formKey.currentState!.validate() || errors.isNotEmpty) return;

    setState(() => _saving = true);
    final body = {
      if (!_editing) 'project_id': _projectId,
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'assignee_id': _assigneeId,
      'priority': _priority,
      'start_date': toApiDate(_start!),
      'due_date': toApiDate(_due!),
      'expected_deliverables': _deliverables.text.trim(),
    };
    try {
      if (_editing) {
        await ApiService.updateTask(widget.task!.id, body);
      } else {
        await ApiService.createTask(body);
      }
      if (!mounted) return;
      showMessage(context, _editing ? 'Tâche modifiée.' : 'Tâche créée et attribuée.');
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
    _title.dispose();
    _description.dispose();
    _deliverables.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Modifier la tâche' : 'Nouvelle tâche')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _init)
              : _form(),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_editing)
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Projet'),
              child: Text(widget.task!.projectName),
            )
          else
            DropdownButtonFormField<int>(
              initialValue: _projects.any((p) => p.id == _projectId) ? _projectId : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: 'Projet *', errorText: _fieldErrors['project_id']),
              items: [for (final p in _projects) DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))],
              onChanged: _selectProject,
            ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _title,
            decoration: InputDecoration(labelText: 'Titre *', errorText: _fieldErrors['title']),
            validator: (v) => (v ?? '').trim().length < 3 ? 'Au moins 3 caractères.' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Description et objectifs', alignLabelWithHint: true),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            key: ValueKey('assignee-$_projectId-${_members.length}'),
            initialValue: _assigneeId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Employé responsable *',
              errorText: _fieldErrors['assignee_id'],
              helperText: _projectId != null && _members.isEmpty ? 'Ajoutez d\'abord des membres au projet.' : null,
            ),
            items: [
              for (final m in _members) DropdownMenuItem(value: m.id, child: Text('${m.fullName}  ·  ${m.jobTitle}')),
            ],
            onChanged: (v) => setState(() => _assigneeId = v),
          ),
          const SizedBox(height: 18),
          Text('Priorité', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          SegmentPicker<String>(
            options: [for (final p in priorities) (p, priorityLabel(p))],
            selected: _priority,
            onChanged: (v) => setState(() => _priority = v),
          ),
          const SizedBox(height: 18),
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
                  label: 'Échéance *',
                  value: _due,
                  errorText: _fieldErrors['due_date'],
                  onChanged: (d) => setState(() => _due = d),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _deliverables,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Livrables attendus',
              hintText: 'Ex. : rapport PDF, maquettes, fichier XLSX',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          SubmitButton(label: _editing ? 'Enregistrer' : 'Créer et attribuer', loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
