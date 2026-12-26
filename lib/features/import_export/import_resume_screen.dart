import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume.dart';
import '../../features/resumes_list/presentation/resumes_providers.dart';
import 'resume_json_codec.dart';

class ImportResumeScreen extends ConsumerStatefulWidget {
  const ImportResumeScreen({super.key});

  @override
  ConsumerState<ImportResumeScreen> createState() => _ImportResumeScreenState();
}

class _ImportResumeScreenState extends ConsumerState<ImportResumeScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ResumeJsonCodec _codec = const ResumeJsonCodec();
  String? _error;
  bool _isImporting = false;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Import resume'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
          children: [
            Text(
              'Paste a Skill Studio JSON backup or plain-text resume.',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Import runs on this device. JSON backups can include JPG/PNG profile photos.',
              style: TextStyle(color: AppColors.secondaryText, height: 1.4),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const ValueKey('resume_import_pick_file'),
              onPressed: _isImporting ? null : _pickFile,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Choose a .json or .txt file'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('resume_import_input'),
              controller: _inputController,
              minLines: 8,
              maxLines: 14,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Resume JSON or text',
                hintText:
                'Name: Alex Doe\n\nExperience\nMobile Engineer | Example Co\n- Built offline-first apps',
                alignLabelWithHint: true,
              ),
              onChanged: (_) {
                if (_error != null) {
                  setState(() => _error = null);
                }
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const ValueKey('resume_import_error'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0x2EFF7A66),
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.primaryText),
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              key: const ValueKey('resume_import_action'),
              onPressed: _isImporting ? null : _import,
              icon: _isImporting
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.background,
                ),
              )
                  : const Icon(Icons.download_outlined),
              label: Text(_isImporting ? 'Importing…' : 'Import as new draft'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Resume',
            extensions: ['json', 'txt'],
            mimeTypes: ['application/json', 'text/plain'],
            uniformTypeIdentifiers: ['public.json', 'public.plain-text'],
          ),
        ],
      );
      if (file == null) {
        return;
      }
      final text = await file.readAsString();
      if (mounted) {
        setState(() {
          _inputController.text = text;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not read that file: $error');
      }
    }
  }

  Future<void> _import() async {
    if (_isImporting) {
      return;
    }
    setState(() {
      _isImporting = true;
      _error = null;
    });
    try {
      final data = await _codec.decode(_inputController.text);
      final repository = await ref.read(resumeImportRepositoryProvider.future);
      final resume = await repository.createFromImport(data);
      await ref.read(resumesListProvider.notifier).reload();
      if (mounted) {
        Navigator.of(context).pop<Resume>(resume);
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not import this resume: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }
}
