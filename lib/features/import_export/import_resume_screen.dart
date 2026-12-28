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
            const Text(
              'Choose a .json backup that you exported from this app.',
              style: TextStyle(color: AppColors.secondaryText, height: 1.4),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('resume_import_pick_file'),
              onPressed: _isImporting ? null : _pickFile,
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(_isImporting ? 'Importing…' : 'Choose JSON file'),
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
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      // No type filter: Android often labels a saved .json file as a generic
      // file and greys it out. The content is validated on import instead.
      final file = await openFile();
      if (file == null) {
        return;
      }
      // Android may still list other files, so they are rejected here.
      final text = (await file.readAsString()).trim();
      if (!mounted) return;
      if (!text.startsWith('{')) {
        setState(() => _error = 'Please choose a .json backup file.');
        return;
      }
      _inputController.text = text;
      await _import();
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
