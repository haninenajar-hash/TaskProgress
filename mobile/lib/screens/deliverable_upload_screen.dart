import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../config.dart';
import '../models/task.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/deliverable_tile.dart';
import '../widgets/form_fields.dart';
import '../widgets/layout.dart';
import '../widgets/states.dart';

/// Dépôt d'un livrable (PDF, DOCX, XLSX, PNG, JPG ; 10 Mo maximum).
class DeliverableUploadScreen extends StatefulWidget {
  final Task task;
  const DeliverableUploadScreen({super.key, required this.task});

  @override
  State<DeliverableUploadScreen> createState() => _DeliverableUploadScreenState();
}

class _DeliverableUploadScreenState extends State<DeliverableUploadScreen> {
  PlatformFile? _file;
  int _size = 0;
  String? _fileError;
  final _note = TextEditingController();
  bool _uploading = false;

  Future<void> _pick() async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Choisir le livrable',
        type: FileType.custom,
        allowedExtensions: AppConfig.allowedExtensions,
      );
      if (file == null) return;
      final size = await file.length() ?? 0;
      final ext = (file.extension ?? '').toLowerCase();
      String? error;
      if (!AppConfig.allowedExtensions.contains(ext)) {
        error = 'Format non accepté. Formats autorisés : PDF, DOCX, XLSX, PNG, JPG.';
      } else if (size > AppConfig.maxUploadBytes) {
        error = 'Fichier trop volumineux (${formatFileSize(size)}). Maximum : 10 Mo.';
      } else if (size == 0) {
        error = 'Le fichier est vide.';
      }
      setState(() {
        _file = file;
        _size = size;
        _fileError = error;
      });
    } catch (_) {
      if (mounted) showMessage(context, "Impossible d'accéder au fichier sélectionné.", error: true);
    }
  }

  Future<void> _upload() async {
    if (_file == null) {
      setState(() => _fileError = 'Sélectionnez un fichier.');
      return;
    }
    if (_fileError != null) return;
    setState(() => _uploading = true);
    try {
      final bytes = await _file!.readAsBytes();
      await ApiService.uploadDeliverable(widget.task.id, bytes, _file!.name, _note.text.trim());
      if (!mounted) return;
      showMessage(context, 'Livrable déposé. Le manager a été notifié.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _fileError = e.fieldErrors['file'] ?? e.message);
    } catch (_) {
      if (mounted) setState(() => _fileError = 'Lecture du fichier impossible. Réessayez.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final t = widget.task;
    return Scaffold(
      appBar: AppBar(title: const Text('Déposer un livrable')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.projectName.toUpperCase(), style: text.labelSmall),
                const SizedBox(height: 4),
                Text(t.title, style: text.titleMedium),
              ],
            ),
          ),
          const SectionHeader('Livrables attendus'),
          Panel(
            padding: const EdgeInsets.all(16),
            child: Text(t.expectedDeliverables.isEmpty ? 'Non précisés par le manager.' : t.expectedDeliverables),
          ),
          const SectionHeader('Fichier'),
          Panel(
            child: _file == null
                ? InkWell(
                    onTap: _pick,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                      child: Column(
                        children: [
                          Icon(Icons.upload_file_outlined, size: 28, color: AppColors.accent),
                          SizedBox(height: 8),
                          Text('Choisir un fichier', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.accent)),
                          SizedBox(height: 4),
                          Text('PDF, DOCX, XLSX, PNG ou JPG — 10 Mo maximum',
                              style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary)),
                        ],
                      ),
                    ),
                  )
                : ListTile(
                    leading: Icon(fileIcon(_file!.extension ?? '')),
                    title: Text(_file!.name, style: text.titleSmall),
                    subtitle: Text('${(_file!.extension ?? '').toUpperCase()}  ·  ${formatFileSize(_size)}'),
                    trailing: TextButton(onPressed: _uploading ? null : _pick, child: const Text('Changer')),
                  ),
          ),
          if (_fileError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(_fileError!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ),
          const SectionHeader('Note pour le manager (facultatif)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _note,
              minLines: 2,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(hintText: 'Ex. : version corrigée suite à vos remarques'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'Après le dépôt, la tâche passe en « En attente de validation » jusqu\'à la décision du manager.',
              style: text.bodySmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SubmitButton(label: 'Déposer le livrable', loading: _uploading, onPressed: _upload),
          ),
        ],
      ),
    );
  }
}
