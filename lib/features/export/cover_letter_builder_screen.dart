import 'dart:async';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'services/cover_letter_pdf_generator.dart';

class CoverLetterBuilderScreen extends StatefulWidget {
  const CoverLetterBuilderScreen({super.key});

  @override
  State<CoverLetterBuilderScreen> createState() =>
      _CoverLetterBuilderScreenState();
}

class _CoverLetterBuilderScreenState extends State<CoverLetterBuilderScreen> {
  final _nameController = TextEditingController();
  final _roleController = TextEditingController();
  final _recipientController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isExporting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _recipientController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  int get _wordCount {
    final text = _bodyController.text.trim();
    if (text.isEmpty) {
      return 0;
    }
    return text.split(RegExp(r'\s+')).length;
  }

  bool get _canExport =>
      !_isExporting &&
          _nameController.text.trim().isNotEmpty &&
          _bodyController.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final missingRequired =
        _nameController.text.trim().isEmpty ||
            _bodyController.text.trim().isEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Cover Letter Builder'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const Text(
            'Drafted and exported offline on your device.',
            style: TextStyle(color: AppColors.secondaryText),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const ValueKey('cover_letter_name'),
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Your name'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('cover_letter_role'),
            controller: _roleController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Role (optional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('cover_letter_recipient'),
            textCapitalization: TextCapitalization.sentences,
            controller: _recipientController,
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
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Letter',
              alignLabelWithHint: true,
              hintText:
              'Explain your interest, relevant experience, and what you can contribute.',
              helperText: '$_wordCount words',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('export_cover_letter'),
            onPressed: _canExport ? _export : null,
            icon: _isExporting
                ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Export PDF'),
          ),
          if (missingRequired) ...[
            const SizedBox(height: 8),
            const Text(
              'Enter your name and letter body to export.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _export() async {
    FocusScope.of(context).unfocus();
    setState(() => _isExporting = true);
    final filename = CoverLetterPdfGenerator.sanitizeFilename(
      '${_nameController.text.trim()} cover letter',
    );
    try {
      // Pre-build PDF bytes before opening the OS print preview so
      // rendering errors fail fast instead of hanging on a blank sheet.
      final pdfBytes = await const CoverLetterPdfGenerator()
          .buildPdf(
        name: _nameController.text,
        role: _roleController.text,
        recipient: _recipientController.text,
        body: _bodyController.text,
      )
          .timeout(const Duration(seconds: 15));

      if (!mounted) {
        return;
      }

      await Printing.layoutPdf(
        name: '$filename.pdf',
        onLayout: (_) async => pdfBytes,
      );
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cover letter rendering timed out. Please try again.'),
          ),
        );
      }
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
