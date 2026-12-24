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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Cover Letter Builder'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.horizontalScreenInset),
        children: [
          const Text(
            'Draft and export locally. Nothing is sent to a service.',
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
            maxLines: 14,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Letter',
              alignLabelWithHint: true,
              hintText:
                  'Explain your interest, relevant experience, and what you can contribute.',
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
            label: const Text('Export PDF'),
          ),
        ],
      ),
    );
  }

  Future<void> _export() async {
    setState(() => _isExporting = true);
    final filename = CoverLetterPdfGenerator.sanitizeFilename(
      '${_nameController.text.trim()} cover letter',
    );
    try {
      await Printing.layoutPdf(
        name: '$filename.pdf',
        onLayout: (_) => const CoverLetterPdfGenerator().buildPdf(
          name: _nameController.text,
          role: _roleController.text,
          recipient: _recipientController.text,
          body: _bodyController.text,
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
