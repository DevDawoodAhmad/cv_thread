import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/daos/app_preferences_dao.dart';
import '../../domain/models/resume.dart';
import '../editor/presentation/editor_providers.dart';
import '../resumes_list/presentation/resumes_providers.dart';
import 'services/cover_letter_pdf_generator.dart';
import 'widgets/cover_letter_preview_screen.dart';

const _draftKey = 'cover_letter_draft';
const _indexKey = 'cover_letter_keys';

/// The preference keys of all saved cover letters.
Future<List<String>> coverLetterKeys(AppPreferencesDao preferences) async {
  final text = await preferences.getString(_indexKey);
  return {
    _draftKey,
    if (text != null) ...(jsonDecode(text) as List<dynamic>).cast<String>(),
  }.toList();
}

const _starters = {
  'Job application':
  'I am writing to apply for the [role] position at [company]. My '
      'background in [skill] matches what you are looking for.\n\n'
      'In my recent work I [result].\n\n'
      'I would welcome the chance to discuss how I can contribute.',
  'Internship':
  'I am a student applying for the [role] internship at [company].\n\n'
      'Through my coursework and projects I have practised [skill], including '
      '[project].\n\n'
      'I would be glad to learn from your team and discuss my application.',
};

class CoverLetterBuilderScreen extends ConsumerStatefulWidget {
  const CoverLetterBuilderScreen({this.draftKey, super.key});

  /// Which saved letter to edit. Null is the first one.
  final String? draftKey;

  @override
  ConsumerState<CoverLetterBuilderScreen> createState() =>
      _CoverLetterBuilderScreenState();
}

class _CoverLetterBuilderScreenState
    extends ConsumerState<CoverLetterBuilderScreen> {
  final _nameController = TextEditingController();
  final _roleController = TextEditingController();
  final _recipientController = TextEditingController();
  final _bodyController = TextEditingController();
  final _companyController = TextEditingController();
  final _closingController = TextEditingController();
  bool _isExporting = false;
  AppPreferencesDao? _preferences;
  Timer? _saveTimer;

  String get _key => widget.draftKey ?? _draftKey;

  Map<String, TextEditingController> get _fields => {
    'name': _nameController,
    'role': _roleController,
    'company': _companyController,
    'recipient': _recipientController,
    'body': _bodyController,
    'closing': _closingController,
  };

  @override
  void initState() {
    super.initState();
    _loadDraft();
  }

  Future<void> _loadDraft() async {
    try {
      final database = await ref.read(appDatabaseProvider).database;
      final preferences = AppPreferencesDao(database);
      final saved = await preferences.getString(_key);
      if (!mounted) {
        return;
      }
      _preferences = preferences;
      if (saved != null) {
        final draft = jsonDecode(saved) as Map<String, dynamic>;
        for (final field in _fields.entries) {
          // Never overwrite something typed while the draft was loading.
          if (field.value.text.isEmpty) {
            field.value.text = draft[field.key] as String? ?? '';
          }
        }
        setState(() {});
      }
    } catch (error) {
      debugPrint('Could not load the cover letter draft: $error');
    }
  }

  void _changed() {
    setState(() {});
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), _saveDraft);
  }

  Future<void> _saveDraft() async {
    final draft = jsonEncode({
      for (final field in _fields.entries) field.key: field.value.text,
    });
    try {
      final preferences = _preferences;
      if (preferences == null) return;
      await preferences.setString(_key, draft);
      final keys = await coverLetterKeys(preferences);
      if (!keys.contains(_key)) {
        await preferences.setString(_indexKey, jsonEncode([...keys, _key]));
      }
    } catch (error) {
      debugPrint('Could not save the cover letter draft: $error');
    }
  }

  Future<void> _fillFromResume(Resume resume) async {
    try {
      final repository = await ref.read(resumeEditorRepositoryProvider.future);
      final data = await repository.load(resume.id!);
      final entries = data.sectionOf('personal')?.entries ?? const [];
      if (!mounted || entries.isEmpty) {
        return;
      }
      _nameController.text = entries.first.entry.title;
      _roleController.text = entries.first.entry.subtitle ?? '';
      _changed();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read that CV: $error')),
        );
      }
    }
  }

  @override
  void dispose() {
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      _saveDraft();
    }
    _companyController.dispose();
    _closingController.dispose();
    _nameController.dispose();
    _roleController.dispose();
    _recipientController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resumes =
        ref.watch(resumesListProvider).asData?.value ?? const <Resume>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Cover Letter Builder'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
          children: [
            const Text(
              'Draft and export locally. Nothing is sent to a service.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 12),
            if (resumes.isNotEmpty)
              PopupMenuButton<Resume>(
                onSelected: _fillFromResume,
                itemBuilder: (context) => [
                  for (final resume in resumes)
                    PopupMenuItem(value: resume, child: Text(resume.title)),
                ],
                child: const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.person_search_outlined),
                  title: Text('Fill name and role from a saved CV'),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                for (final starter in _starters.entries)
                  ActionChip(
                    label: Text('${starter.key} starter'),
                    onPressed: _bodyController.text.trim().isNotEmpty
                        ? null
                        : () {
                      _bodyController.text = starter.value;
                      _changed();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cover_letter_name'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _changed(),
              decoration: const InputDecoration(labelText: 'Your name'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cover_letter_role'),
              controller: _roleController,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _changed(),
              decoration: const InputDecoration(labelText: 'Role (optional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cover_letter_company'),
              controller: _companyController,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _changed(),
              decoration: const InputDecoration(
                labelText: 'Company (optional)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cover_letter_recipient'),
              textCapitalization: TextCapitalization.sentences,
              controller: _recipientController,
              onChanged: (_) => _changed(),
              decoration: const InputDecoration(
                labelText: 'Greeting (optional)',
                hintText: 'Dear Hiring Manager,',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cover_letter_body'),
              controller: _bodyController,
              minLines: 8,
              maxLines: 14,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _changed(),
              decoration: const InputDecoration(
                labelText: 'Letter',
                alignLabelWithHint: true,
                hintText:
                'Explain your interest, relevant experience, and what you can contribute.',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cover_letter_closing'),
              controller: _closingController,
              onChanged: (_) => _changed(),
              decoration: const InputDecoration(
                labelText: 'Closing (optional)',
                hintText: 'Sincerely,',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const ValueKey('export_cover_letter'),
              onPressed:
              _isExporting ||
                  _nameController.text.trim().isEmpty ||
                  _bodyController.text.trim().isEmpty
                  ? null
                  : _export,
              icon: _isExporting
                  ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Preview and export PDF'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export() async {
    setState(() => _isExporting = true);
    final filename = CoverLetterPdfGenerator.sanitizeFilename(
      '${_nameController.text.trim()} cover letter',
    );
    try {
      final bytes = await const CoverLetterPdfGenerator().buildPdf(
        name: _nameController.text,
        role: _roleController.text,
        company: _companyController.text,
        recipient: _recipientController.text,
        body: _bodyController.text,
        closing: _closingController.text,
      );
      if (!mounted) {
        return;
      }
      setState(() => _isExporting = false);
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (context) => SafeArea(
            top: false,
            child: CoverLetterPreviewScreen(
              bytes: bytes,
              fileName: '$filename.pdf',
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export cover letter: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }
}
