import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/resume_editor_data.dart';
import '../editor/presentation/editor_providers.dart';
import '../editor/user_details_editor_screen.dart';
import '../notifications/notification_preferences.dart';
import '../smart_phrases/ats_checker_screen.dart';
import 'services/device_file_saver.dart';
import 'services/pdf_rasterizer.dart';
import 'services/resume_docx_generator.dart';
import 'services/resume_pdf_generator.dart';
import 'services/bracket_placeholder_finder.dart';
import '../import_export/resume_json_codec.dart';

class ExportResumeScreen extends ConsumerStatefulWidget {
  const ExportResumeScreen({required this.resumeId, super.key});

  final int resumeId;

  @override
  ConsumerState<ExportResumeScreen> createState() => _ExportResumeScreenState();
}

class _ExportResumeScreenState extends ConsumerState<ExportResumeScreen>
    with WidgetsBindingObserver {
  String? _filename;
  bool _isExporting = false;
  bool _saveCancelled = false;
  String? _savedUri;
  String? _savedMime;
  bool _wasBackgrounded = false;
  final _generator = const ResumePdfGenerator();
  final _docxGenerator = const ResumeDocxGenerator();
  final _placeholderFinder = const BracketPlaceholderFinder();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationPreferencesProvider);
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Export'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          TextButton.icon(
            key: const ValueKey('export_done'),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.home_outlined),
            label: const Text('Home'),
          ),
        ],
      ),
      body: editor.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => _ExportError(
          error: error,
          onRetry: () =>
              ref.read(resumeEditorProvider(widget.resumeId).notifier).reload(),
        ),
        data: (data) => _buildExportOptions(data),
      ),
    );
  }

  Widget _buildExportOptions(ResumeEditorData data) {
    final defaultFilename = ResumePdfGenerator.sanitizeFilename(
      data.resume.title,
    );
    final filename = ResumePdfGenerator.sanitizeFilename(
      _filename ?? defaultFilename,
    );
    final placeholders = _placeholderFinder.find(data);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: AppTheme.softShadow,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0x1FC2410C),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.description_outlined,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your CV is ready',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'A4 PDF with selectable text',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'File name',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: AppColors.primaryText),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const ValueKey('export_filename'),
                initialValue: defaultFilename,
                onChanged: (value) => setState(() => _filename = value),
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  suffixText: '.pdf',
                  hintText: 'my_resume',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    borderSide: const BorderSide(color: Color(0xFFEBD3B5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    borderSide: const BorderSide(color: Color(0xFFEBD3B5)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (placeholders.isNotEmpty) ...[
          Container(
            key: const ValueKey('export_placeholder_warning'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0x1FC2410C),
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${placeholders.length} bracket placeholder'
                      '${placeholders.length == 1 ? ' still needs' : 's still need'} your details.',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'For example: ${placeholders.first.token} · '
                      '${placeholders.first.sectionTitle}',
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
                TextButton.icon(
                  key: const ValueKey('review_export_placeholder'),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (context) => UserDetailsEditorScreen(
                        resumeId: widget.resumeId,
                        returnOnSave: true,
                        initialStep: _editorStepForSection(
                          placeholders.first.sectionType,
                        ),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text('Review ${placeholders.first.sectionTitle}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('export_primary_action'),
            onPressed: _isExporting
                ? null
                : () => _primaryExport(data, filename),
            style: FilledButton.styleFrom(shape: const StadiumBorder()),
            icon: _isExporting
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.background,
              ),
            )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(kIsWeb ? 'Download PDF' : 'Save PDF'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('export_word_action'),
            onPressed: _isExporting ? null : () => _exportWord(data, filename),
            icon: const Icon(Icons.description_outlined),
            label: const Text('Export Word (.docx)'),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isExporting ? null : () => _share(data, filename),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isExporting
                    ? null
                    : () => _printOrSave(data, filename),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Print / Save'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'To keep links clickable, use Share. Printing to PDF can remove them.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
        ),
        ExpansionTile(
          title: const Text('More options'),
          shape: const Border(),
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('export_word_exact_action'),
                onPressed: _isExporting
                    ? null
                    : () => _exportWord(data, filename, sameAsPreview: true),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Export Word (same as preview)'),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Pages are pictures: not editable, links not clickable, and job '
                    'application systems cannot read them.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('export_json_backup_action'),
                onPressed: _isExporting ? null : () => _backupJson(data, filename),
                icon: const Icon(Icons.backup_outlined),
                label: const Text('Back up JSON'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Material(
          color: const Color(0x1FC2410C),
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          child: InkWell(
            key: const ValueKey('export_ats_banner'),
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (context) =>
                    AtsCheckerScreen(initialResumeId: widget.resumeId),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    color: AppColors.aiAccent,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cover Letter / ATS Checklist',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Review your CV with offline, rule-based checks.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.aiAccent,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Generated on this device. No account or paid AI service required.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _primaryExport(ResumeEditorData data, String filename) async {
    await _runExport(() async {
      if (kIsWeb) {
        final bytes = await _generator.buildPdf(data);
        await Printing.sharePdf(bytes: bytes, filename: '$filename.pdf');
      } else {
        final bytes = await _generator.buildPdf(data);
        await _deliver(bytes, '$filename.pdf', 'application/pdf');
      }
    }, format: 'PDF');
  }

  Future<void> _printOrSave(ResumeEditorData data, String filename) async {
    await _runExport(() async {
      final bytes = await _generator.buildPdf(data);
      await Printing.layoutPdf(
        name: '$filename.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) async => bytes,
      );
    }, format: 'PDF');
  }

  Future<void> _share(ResumeEditorData data, String filename) async {
    await _runExport(() async {
      final bytes = await _generator.buildPdf(data);
      await Printing.sharePdf(bytes: bytes, filename: '$filename.pdf');
    }, format: 'PDF');
  }

  Future<void> _exportWord(
      ResumeEditorData data,
      String filename, {
        bool sameAsPreview = false,
      }) async {
    await _runExport(() async {
      final bytes = sameAsPreview
          ? _docxGenerator.buildPageImageDocx(
        await rasterizePdf(await _generator.buildPdf(data), dpi: 200),
      )
          : await _docxGenerator.buildDocx(data);
      await _deliver(
        bytes,
        '$filename.docx',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
    }, format: 'Word');
  }

  Future<void> _backupJson(ResumeEditorData data, String filename) async {
    await _runExport(() async {
      final json = await const ResumeJsonCodec().encode(data);
      final jsonName = '${ResumePdfGenerator.sanitizeFilename(filename)}.json';
      await _deliver(utf8.encode(json), jsonName, 'application/json');
    }, format: 'JSON');
  }

  /// Opens the "save to" screen, then offers sharing from the confirmation.
  Future<void> _deliver(
      Uint8List bytes,
      String fileName,
      String mimeType,
      ) async {
    if (!DeviceFileSaver.canSave) {
      await DeviceFileSaver.share(bytes, fileName, mimeType);
      return;
    }
    final saved = await DeviceFileSaver.save(bytes, fileName, mimeType);
    if (saved == null) {
      _saveCancelled = true;
      return;
    }
    _savedUri = DeviceFileSaver.canOpen ? saved : null;
    _savedMime = mimeType;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved $fileName'),
          action: SnackBarAction(
            label: DeviceFileSaver.canOpen ? 'Open' : 'Share',
            onPressed: () async {
              if (!await DeviceFileSaver.open(saved, mimeType)) {
                await DeviceFileSaver.share(bytes, fileName, mimeType);
              }
            },
          ),
        ),
      );
    }
  }

  Future<void> _runExport(
      Future<void> Function() action, {
        required String format,
      }) async {
    if (_isExporting || !await _confirmPlaceholders(format)) {
      return;
    }
    if (!mounted) {
      return;
    }
    _wasBackgrounded = false;
    _saveCancelled = false;
    _savedUri = null;
    setState(() => _isExporting = true);
    var completed = false;
    try {
      await action();
      completed = !_saveCancelled;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export file: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
    final notificationsEnabled =
        ref.read(notificationPreferencesProvider).asData?.value.enabled ??
            false;
    if (completed &&
        (_savedUri != null || _wasBackgrounded) &&
        notificationsEnabled) {
      try {
        await ref
            .read(localNotificationGatewayProvider)
            .showExportCompleted(
          format,
          uri: _savedUri,
          mimeType: _savedMime,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$format export completed, but its local notification failed: $error',
              ),
            ),
          );
        }
      }
    }
  }

  Future<bool> _confirmPlaceholders(String format) async {
    final data = ref.read(resumeEditorProvider(widget.resumeId)).asData?.value;
    if (format == 'JSON' ||
        data == null ||
        _placeholderFinder.find(data).isEmpty) {
      return true;
    }
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export with placeholders?'),
        content: const Text(
          'Text such as [X hours] is still in your CV and will appear in the '
              'exported file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Go back'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Export anyway'),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  int _editorStepForSection(String sectionType) =>
      switch (sectionType.toLowerCase()) {
        'education' => 1,
        'experience' => 2,
        'skills' => 3,
        'extras' => 4,
        _ => 0,
      };
}

class _ExportError extends StatelessWidget {
  const _ExportError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Could not load this CV: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}