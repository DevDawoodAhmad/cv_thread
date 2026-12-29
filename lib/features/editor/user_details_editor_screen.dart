import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../templates/photo_frame.dart';
import '../../core/motion.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/bullet.dart';
import '../../domain/models/entry.dart';
import '../../domain/models/link_brand.dart';
import '../../domain/models/personal_details.dart';
import '../../domain/models/resume_editor_data.dart';
import '../../domain/models/resume_date_format.dart';
import 'data/education_gap_analyzer.dart';
import '../../widgets/local_profile_photo.dart';
import 'data/role_recommendations.dart';
import 'data/rewrite_presets.dart';
import 'services/local_photo_store.dart';
import 'widgets/month_year_picker.dart';
import 'widgets/photo_crop_screen.dart';
import '../templates/template_catalog.dart';
import '../smart_phrases/smart_phrase_bank_sheet.dart';
import '../export/services/bracket_placeholder_finder.dart';
import '../templates/template_selection_screen.dart';
import 'presentation/editor_providers.dart';

const _baseStepNames = [
  'Personal',
  'Education',
  'Experience',
  'Skills',
  'Extras',
];

class UserDetailsEditorScreen extends ConsumerStatefulWidget {
  const UserDetailsEditorScreen({
    required this.resumeId,
    this.initialStep = 0,
    this.returnOnSave = false,
    super.key,
  });

  final int resumeId;
  final int initialStep;

  /// Used by "Fix" and "Review" links: save, then go back to the caller.
  final bool returnOnSave;

  @override
  ConsumerState<UserDetailsEditorScreen> createState() =>
      _UserDetailsEditorScreenState();
}

class _UserDetailsEditorScreenState
    extends ConsumerState<UserDetailsEditorScreen> {
  final _fullNameController = TextEditingController();
  final _headlineController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _summaryController = TextEditingController();
  final _skillController = TextEditingController();
  final Map<String, TextEditingController> _linkControllers = {
    for (final label in professionalLinkLabels) label: TextEditingController(),
  };
  final Set<String> _visibleLinkLabels = {};
  final Map<int, _EntryDraft> _entryDrafts = {};
  final Map<int, String> _bulletDrafts = {};
  late int _currentStep;
  bool _personalHydrated = false;
  bool _isSaving = false;
  String? _photoPath;
  bool _includePhoto = false;
  bool _isChoosingPhoto = false;
  bool _linksExpanded = false;
  bool _recommendationsDismissed = false;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep < 0
        ? 0
        : widget.initialStep >= _baseStepNames.length
        ? _baseStepNames.length - 1
        : widget.initialStep;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _headlineController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _summaryController.dispose();
    _skillController.dispose();
    for (final controller in _linkControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));
    final data = editor.asData?.value;
    if (data != null) {
      _hydratePersonalDetails(data);
    }

    return PopScope(
      canPop: data == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          toolbarHeight: 60,
          titleSpacing: 0,
          title: data == null
              ? null
              : _EditorStepper(
            stepNames: _stepNamesFor(data),
            currentStep: _currentStep,
            onStepSelected: _jumpToStep,
          ),
          bottom: data == null
              ? null
              : PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / _stepNamesFor(data).length,
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.raisedSurface,
            ),
          ),
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          actions: [
            if (data != null)
              IconButton(
                key: const ValueKey('manage_resume_sections'),
                tooltip: 'Manage sections',
                onPressed: _isSaving ? null : _manageSections,
                icon: const Icon(Icons.tune),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: editor.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (error, stackTrace) => _EditorLoadError(
              error: error,
              onRetry: () => ref
                  .read(resumeEditorProvider(widget.resumeId).notifier)
                  .reload(),
            ),
            data: (resumeData) => Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                    child: FadeOnChange(
                      value: _currentStep,
                      child: _buildCurrentStep(resumeData),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: data == null
            ? null
            : _EditorBottomBar(
          isSaving: _isSaving,
          onBack: _handleBack,
          onContinue: () => _saveAndContinue(data),
          continueLabel: widget.returnOnSave
              ? 'Save and return'
              : 'Save and continue',
        ),
      ),
    );
  }

  Widget _buildCurrentStep(ResumeEditorData data) {
    final customSections = _customSections(data);
    if (_currentStep >= _baseStepNames.length) {
      final customIndex = _currentStep - _baseStepNames.length;
      if (customIndex >= customSections.length) {
        return const _MissingSection(title: 'Custom section');
      }
      final section = customSections[customIndex];
      return _buildEntryStep(
        data,
        type: section.section.type,
        sectionOverride: section,
        title: section.section.title,
        addLabel: 'Add entry',
        emptyMessage: 'Add entries to ${section.section.title}.',
        entryTitleLabel: 'Title',
        entrySubtitleLabel: 'Details',
        showBullets: true,
        showSmartPhrases: false,
      );
    }
    return switch (_currentStep) {
      0 => _buildPersonalStep(data),
      1 => _buildEntryStep(
        data,
        type: 'education',
        title: _titleOf(data, 'education'),
        addLabel: 'Add another education',
        emptyMessage: 'Add a degree, course, or other education.',
        entryTitleLabel: 'Degree',
        entrySubtitleLabel: 'Institution',
      ),
      2 => _buildEntryStep(
        data,
        type: 'experience',
        title: _titleOf(data, 'experience'),
        addLabel: 'Add another experience',
        emptyMessage: 'Add a role to highlight your experience.',
        entryTitleLabel: 'Role / Title',
        entrySubtitleLabel: 'Company',
        showBullets: true,
        showCurrentToggle: true,
        showSmartPhrases: false,
      ),
      3 => _buildSkillsStep(data),
      _ => _buildEntryStep(
        data,
        type: 'extras',
        title: _titleOf(data, 'extras') == 'Extras'
            ? 'Projects, Certifications, or Languages'
            : _titleOf(data, 'extras'),
        addLabel: 'Add an extra entry',
        emptyMessage: 'Add projects, certifications, languages, or awards.',
        entryTitleLabel: 'Project, certification, or language',
        entrySubtitleLabel: 'Organization / Details',
        showBullets: true,
      ),
    };
  }

  Widget _buildPersonalStep(ResumeEditorData data) {
    final templateSupportsPhoto = cvTemplateSupportsPhoto(
      data.resume.templateId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(
          title: 'Personal details',
          description: 'Add the best way for employers to reach you.',
        ),
        const SizedBox(height: 10),
        Center(
          child: Column(
            children: [
              Semantics(
                button: true,
                label: _photoPath == null
                    ? 'Add profile photo'
                    : 'Change photo',
                child: InkWell(
                  key: const ValueKey('choose_profile_photo'),
                  customBorder: const CircleBorder(),
                  onTap: _isChoosingPhoto ? null : _chooseProfilePhoto,
                  child: Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.raisedSurface,
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    child: _isChoosingPhoto
                        ? const CircularProgressIndicator(strokeWidth: 2)
                        : _photoPath != null
                        ? ClipOval(
                      child: LocalProfilePhoto(
                        path: _photoPath!,
                        size: 92,
                      ),
                    )
                        : const Icon(
                      Icons.add_a_photo_outlined,
                      size: 30,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _photoPath == null ? 'Add profile photo' : 'Tap to change',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
              if (_photoPath != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      key: const ValueKey('crop_profile_photo'),
                      tooltip: 'Crop photo',
                      onPressed: _isChoosingPhoto ? null : _recropPhoto,
                      icon: const Icon(Icons.crop),
                    ),
                    IconButton(
                      key: const ValueKey('remove_profile_photo'),
                      tooltip: 'Remove photo',
                      onPressed: () => setState(() {
                        _photoPath = null;
                        _includePhoto = false;
                      }),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              if (_photoPath != null &&
                  data.resume.templateId.startsWith('studio_'))
                PhotoSizeControl(
                  key: ValueKey(_photoPath),
                  resumeId: widget.resumeId,
                  templateId: data.resume.templateId,
                  photoPath: _photoPath!,
                ),
            ],
          ),
        ),
        if (_photoPath != null) ...[
          SwitchListTile(
            key: const ValueKey('include_profile_photo'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Include photo on CV'),
            subtitle: Text(
              templateSupportsPhoto
                  ? 'Turn off for ATS no-photo mode.'
                  : 'This ATS-friendly template always omits photos.',
            ),
            value: _includePhoto && templateSupportsPhoto,
            onChanged: templateSupportsPhoto
                ? (value) => setState(() => _includePhoto = value)
                : null,
            activeTrackColor: AppColors.primary,
          ),
        ],
        const SizedBox(height: 12),
        _inputField(
          'Full name',
          _fullNameController,
          key: 'personal_full_name',
        ),
        _inputField(
          'Headline / Role',
          _headlineController,
          key: 'personal_headline',
          onChanged: (_) => setState(() {}),
        ),
        _inputField(
          'Email',
          _emailController,
          key: 'personal_email',
          keyboardType: TextInputType.emailAddress,
        ),
        _inputField(
          'Phone',
          _phoneController,
          key: 'personal_phone',
          keyboardType: TextInputType.phone,
        ),
        _inputField('Location', _locationController, key: 'personal_location'),
        _inputField(
          'Short Summary',
          _summaryController,
          key: 'personal_summary',
          maxLines: 4,
        ),
        if (_linksExpanded) ...[
          const SizedBox(height: 8),
          Text(
            'Professional links (optional)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.primaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
          // Room for the floating label of the first link field.
          const SizedBox(height: 14),
          for (final label in professionalLinkLabels)
            if (_visibleLinkLabels.contains(label))
              _inputField(
                label,
                _linkControllers[label]!,
                key:
                'personal_link_${label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}',
                keyboardType: TextInputType.url,
                errorText: _urlError(_linkControllers[label]!.text),
                icon: LinkBrand.of(label, _linkControllers[label]!.text).icon,
                onChanged: (_) => setState(() {}),
              ),
        ],
        if (_visibleLinkLabels.length < professionalLinkLabels.length)
          TextButton.icon(
            key: const ValueKey('add_professional_links'),
            onPressed: () => setState(() {
              _linksExpanded = true;
              _visibleLinkLabels.addAll(professionalLinkLabels);
            }),
            icon: const Icon(Icons.add_link),
            label: const Text('Add LinkedIn, GitHub or portfolio links'),
          ),
        if (!_recommendationsDismissed &&
            (_headlineController.text.trim().isNotEmpty ||
                (data.sectionOf('skills')?.entries.isNotEmpty ?? false)))
          _roleRecommendationsCard(data),
      ],
    );
  }

  Future<void> _chooseProfilePhoto() async {
    setState(() => _isChoosingPhoto = true);
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 2000,
        maxHeight: 2000,
      );
      if (selected == null || !mounted) {
        return;
      }
      if (await selected.length() > 10 * 1024 * 1024) {
        _showError('Choose a photo smaller than 10 MB.');
        return;
      }
      final bytes = await selected.readAsBytes();
      // Check the file's first bytes, because a file name can be wrong.
      final isJpg = bytes.length > 4 && bytes[0] == 0xFF && bytes[1] == 0xD8;
      final isPng = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50;
      if (!isJpg && !isPng) {
        _showError('Choose a JPG or PNG photo.');
        return;
      }
      final path = await _cropAndSave(bytes);
      if (path != null && mounted) {
        final templateId = ref
            .read(resumeEditorProvider(widget.resumeId))
            .asData
            ?.value
            .resume
            .templateId;
        setState(() {
          _photoPath = path;
          _includePhoto =
              templateId != null && cvTemplateSupportsPhoto(templateId);
        });
      }
    } catch (error) {
      _showError('That photo could not be used. Try another JPG or PNG.');
    } finally {
      if (mounted) {
        setState(() => _isChoosingPhoto = false);
      }
    }
  }

  /// Null when the user cancels.
  Future<String?> _cropAndSave(Uint8List bytes) async {
    if (!mounted) {
      return null;
    }
    final cropped = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (context) => PhotoCropScreen(bytes: bytes)),
    );
    return cropped == null ? null : LocalPhotoStore.saveBytes(cropped, 'png');
  }

  Future<void> _recropPhoto() async {
    setState(() => _isChoosingPhoto = true);
    try {
      final bytes = await LocalPhotoStore.read(_photoPath!);
      if (bytes == null) {
        throw StateError('The saved photo is missing.');
      }
      final path = await _cropAndSave(bytes);
      if (path != null && mounted) {
        setState(() => _photoPath = path);
      }
    } catch (error) {
      _showError('Could not crop photo: $error');
    } finally {
      if (mounted) {
        setState(() => _isChoosingPhoto = false);
      }
    }
  }

  Widget _buildEntryStep(
      ResumeEditorData data, {
        required String type,
        ResumeEditorSection? sectionOverride,
        required String title,
        required String addLabel,
        required String emptyMessage,
        required String entryTitleLabel,
        required String entrySubtitleLabel,
        bool showBullets = false,
        bool showCurrentToggle = false,
        bool showSmartPhrases = false,
      }) {
    final sectionData = sectionOverride ?? data.sectionOf(type);
    if (sectionData == null) {
      return _MissingSection(title: title);
    }
    final sectionId = sectionData.section.id;
    if (sectionId == null) {
      return _MissingSection(title: title);
    }
    final educationWarnings = type == 'education'
        ? analyzeEducationGaps([
      for (final item in sectionData.entries)
        (_entryDrafts[item.entry.id] ?? _EntryDraft.fromEntry(item.entry))
            .toEntry(item.entry),
    ])
        : const <EducationGapWarning>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(title: title, description: _descriptionForSection(type)),
        if (educationWarnings.isNotEmpty)
          _EducationGapBanner(warnings: educationWarnings),
        const SizedBox(height: 20),
        if (sectionData.entries.isEmpty) _EmptyEntries(message: emptyMessage),
        for (final item in sectionData.entries)
          _EntryEditorCard(
            key: ValueKey('entry-card-${item.entry.id}'),
            item: item,
            sectionType: type,
            entryTitleLabel: entryTitleLabel,
            entrySubtitleLabel: entrySubtitleLabel,
            showBullets: showBullets,
            showCurrentToggle: showCurrentToggle,
            showSmartPhrases: showSmartPhrases,
            initialDraft:
            _entryDrafts[item.entry.id] ??
                _EntryDraft.fromEntry(item.entry),
            initialBulletDrafts: _bulletDrafts,
            onDraftChanged: (draft) {
              final id = item.entry.id;
              if (id != null && mounted) {
                setState(() => _entryDrafts[id] = draft);
              }
            },
            onBulletChanged: (bulletId, content) {
              _bulletDrafts[bulletId] = content;
            },
            onAddBullet: (entryId, content) => _addBullet(entryId, content),
            onDeleteBullet: _deleteBullet,
            onDelete: () => _deleteEntry(item.entry),
            onSmartPhrases: () => _openSmartPhrases(item.entry.id!),
            onReplacePlaceholder: (content) =>
                _replaceInlinePlaceholder(content),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: ValueKey('add-entry-$type'),
            onPressed: () => _addEntry(sectionId: sectionId),
            icon: const Icon(Icons.add),
            label: Text(addLabel),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.teal),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkillsStep(ResumeEditorData data) {
    final sectionData = data.sectionOf('skills');
    final sectionId = sectionData?.section.id;
    if (sectionData == null || sectionId == null) {
      return const _MissingSection(title: 'Skills');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepTitle(
          title: _titleOf(data, 'skills'),
          description: 'Add skills that match the role you are targeting.',
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('skill_quick_add_field'),
                controller: _skillController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Add a skill',
                  hintText: 'e.g. Flutter',
                ),
                onSubmitted: (_) => _addSkill(sectionId),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              key: const ValueKey('add_skill_button'),
              onPressed: () => _addSkill(sectionId),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                fixedSize: const Size(52, 52),
              ),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (sectionData.entries.isEmpty)
          const _EmptyEntries(message: 'Your skills will appear here.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in sectionData.entries)
              InputChip(
                key: ValueKey('skill-chip-${item.entry.id}'),
                label: Text(item.entry.title),
                onDeleted: item.entry.id == null
                    ? null
                    : () => _deleteEntry(item.entry),
                deleteIconColor: AppColors.aiAccent,
                backgroundColor: AppColors.raisedSurface,
                labelStyle: const TextStyle(color: AppColors.primaryText),
                side: BorderSide.none,
              ),
          ],
        ),
      ],
    );
  }

  Widget _roleRecommendationsCard(ResumeEditorData data) {
    final recommendation = recommendRoleAndSkills(
      targetRole: _headlineController.text,
      selectedSkills: [
        for (final item in data.sectionOf('skills')?.entries ?? const [])
          item.entry.title,
        _skillController.text,
      ],
    );
    return Container(
      key: const ValueKey('role_recommendations'),
      margin: const EdgeInsets.only(top: 18, bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, color: AppColors.aiAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Optional ideas · ${recommendation.category}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('dismiss_role_recommendations'),
                tooltip: 'Dismiss suggestions',
                onPressed: () =>
                    setState(() => _recommendationsDismissed = true),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          const Text(
            'Links to consider',
            style: TextStyle(color: AppColors.secondaryText),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            children: [
              for (final label in recommendation.linkLabels)
                Chip(
                  label: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AppColors.raisedSurface,
                  labelStyle: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 11,
                  ),
                  side: BorderSide.none,
                ),
            ],
          ),
          TextButton.icon(
            key: const ValueKey('apply_recommended_links'),
            onPressed: () => setState(() {
              _linksExpanded = true;
              _visibleLinkLabels.addAll(recommendation.linkLabels);
            }),
            icon: const Icon(Icons.add_link, size: 18),
            label: const Text('Add these optional link fields'),
          ),
        ],
      ),
    );
  }

  Widget _inputField(
      String label,
      TextEditingController controller, {
        required String key,
        TextInputType? keyboardType,
        int maxLines = 1,
        ValueChanged<String>? onChanged,
        String? errorText,
        IconData? icon,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        key: ValueKey(key),
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization:
        keyboardType == TextInputType.emailAddress ||
            keyboardType == TextInputType.url
            ? TextCapitalization.none
            : TextCapitalization.words,
        maxLines: maxLines,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          prefixIcon: icon == null
              ? null
              : Padding(
            padding: const EdgeInsets.all(14),
            child: Icon(icon, size: 18),
          ),
        ),
      ),
    );
  }

  String? _urlError(String value) {
    final text = value.trim();
    if (text.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    final valid =
        !text.contains(' ') &&
            uri != null &&
            (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.contains('.');
    return valid ? null : 'Enter a valid link, e.g. github.com/yourname';
  }

  void _hydratePersonalDetails(ResumeEditorData data) {
    if (_personalHydrated) {
      return;
    }
    final personal = data.sectionOf('personal');
    final entry = personal?.entries.isNotEmpty == true
        ? personal!.entries.first
        : null;
    if (entry != null) {
      _fullNameController.text = entry.entry.title;
      _headlineController.text = entry.entry.subtitle ?? '';
      _locationController.text = entry.entry.location ?? '';
      _emailController.text = _personalBulletValue(entry.bullets, 'Email:');
      _phoneController.text = _personalBulletValue(entry.bullets, 'Phone:');
      _summaryController.text = _personalBulletValue(entry.bullets, 'Summary:');
      for (final label in professionalLinkLabels) {
        final value = _personalBulletValue(entry.bullets, '$label:');
        _linkControllers[label]!.text = value;
        if (value.isNotEmpty) {
          _visibleLinkLabels.add(label);
        }
      }
      _linksExpanded = _visibleLinkLabels.isNotEmpty;
      _photoPath = entry.entry.photoPath;
      _includePhoto = entry.entry.includePhoto;
    }
    _personalHydrated = true;
  }

  String _personalBulletValue(List<Bullet> bullets, String label) {
    for (final bullet in bullets) {
      if (bullet.content.startsWith(label)) {
        return bullet.content.substring(label.length).trim();
      }
    }
    return '';
  }

  String _descriptionForSection(String type) => switch (type) {
    'education' => 'Add schools, degrees, and relevant dates.',
    'experience' => 'Show your impact with strong, specific achievements.',
    'custom' => 'Add details and achievements for this section.',
    _ => 'Include relevant work that supports your application.',
  };

  List<ResumeEditorSection> _customSections(ResumeEditorData data) => data
      .sections
      .where((section) => section.section.type == 'custom')
      .toList(growable: false);

  /// The user's name for a built-in section.
  String _titleOf(ResumeEditorData data, String type) =>
      data.sectionOf(type)?.section.title ??
          '${type[0].toUpperCase()}${type.substring(1)}';

  List<String> _stepNamesFor(ResumeEditorData data) => [
    _baseStepNames.first,
    for (final type in const ['education', 'experience', 'skills', 'extras'])
      _titleOf(data, type),
    for (final section in _customSections(data)) section.section.title,
  ];

  Future<void> _manageSections() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _SectionManagerDialog(resumeId: widget.resumeId),
    );
    if (!mounted) {
      return;
    }
    final data = ref.read(resumeEditorProvider(widget.resumeId)).asData?.value;
    if (data != null) {
      final lastStep = _stepNamesFor(data).length - 1;
      setState(() {
        if (_currentStep > lastStep) {
          _currentStep = lastStep;
        }
      });
    }
  }

  Future<void> _addEntry({required int sectionId}) async {
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .addEntry(sectionId: sectionId, title: '');
    } catch (error) {
      _showError('Could not add entry: $error');
    }
  }

  Future<void> _addSkill(int sectionId) async {
    final value = _skillController.text.trim();
    if (value.isEmpty) {
      return;
    }
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .addEntry(sectionId: sectionId, title: value);
      _skillController.clear();
    } catch (error) {
      _showError('Could not add skill: $error');
    }
  }

  Future<void> _deleteEntry(Entry entry) async {
    final id = entry.id;
    if (id == null) {
      return;
    }
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .deleteEntry(id);
      _entryDrafts.remove(id);
    } catch (error) {
      _showError('Could not delete entry: $error');
    }
  }

  Future<void> _addBullet(int entryId, String content) async {
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .addBullet(entryId, content);
    } catch (error) {
      _showError('Could not add bullet: $error');
    }
  }

  Future<void> _deleteBullet(int bulletId) async {
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .deleteBullet(bulletId);
      _bulletDrafts.remove(bulletId);
    } catch (error) {
      _showError('Could not delete bullet: $error');
    }
  }

  Future<void> _openSmartPhrases(int entryId) {
    return SmartPhraseBankSheet.show(
      context,
      onPhraseSelected: (phrase) async {
        await ref
            .read(resumeEditorProvider(widget.resumeId).notifier)
            .addBullet(entryId, phrase.content);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Phrase added.')));
        }
      },
    ).then((_) {});
  }

  Future<String?> _replaceInlinePlaceholder(String currentContent) async {
    final phrase = await SmartPhraseBankSheet.show(
      context,
      onPhraseSelected: (_) async {},
    );
    if (phrase == null) {
      return null;
    }
    final replaced = BracketPlaceholderFinder.replaceFirst(
      currentContent,
      phrase.content,
    );
    if (replaced == null) {
      _showError('That bullet no longer contains a placeholder.');
      return null;
    }
    return replaced;
  }

  Future<void> _jumpToStep(int targetStep) async {
    if (targetStep == _currentStep || _isSaving) {
      return;
    }
    final data = ref.read(resumeEditorProvider(widget.resumeId)).asData?.value;
    if (data == null) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _saveCurrentStep(data);
      if (mounted) {
        setState(() => _currentStep = targetStep);
      }
    } catch (error) {
      _showError('Could not save this step: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _saveAndContinue(ResumeEditorData data) async {
    if (_isSaving) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _saveCurrentStep(data);
      if (!mounted) {
        return;
      }
      if (widget.returnOnSave) {
        Navigator.of(context).pop();
        return;
      }
      if (_currentStep < _stepNamesFor(data).length - 1) {
        setState(() => _currentStep++);
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (context) =>
                TemplateSelectionScreen(resumeId: widget.resumeId),
          ),
        );
      }
    } catch (error) {
      _showError('Could not save this step: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _saveCurrentStep(ResumeEditorData data) async {
    final notifier = ref.read(resumeEditorProvider(widget.resumeId).notifier);
    if (_currentStep == 0) {
      await notifier.savePersonalDetails(
        PersonalDetails(
          fullName: _fullNameController.text,
          headline: _headlineController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          location: _locationController.text,
          summary: _summaryController.text,
          photoPath: _photoPath,
          includePhoto: _includePhoto,
          professionalLinks: {
            for (final label in professionalLinkLabels)
              label: _linkControllers[label]!.text.trim(),
          },
        ),
      );
      return;
    }
    if (_currentStep == 3) {
      return;
    }

    final customSections = _customSections(data);
    final section = _currentStep >= _baseStepNames.length
        ? (() {
      final index = _currentStep - _baseStepNames.length;
      return index < customSections.length ? customSections[index] : null;
    })()
        : data.sectionOf(switch (_currentStep) {
      1 => 'education',
      2 => 'experience',
      _ => 'extras',
    });
    if (section == null) {
      throw StateError('The current section could not be found.');
    }
    await _saveSectionEntries(notifier, section);
  }

  Future<void> _saveSectionEntries(
      ResumeEditorNotifier notifier,
      ResumeEditorSection section,
      ) async {
    for (final item in section.entries) {
      final entryId = item.entry.id;
      if (entryId == null) {
        continue;
      }
      final draft = _entryDrafts[entryId] ?? _EntryDraft.fromEntry(item.entry);
      if (!draft.hasValidDateOrder) {
        throw const FormatException(
          'End date must be the same as or later than start date.',
        );
      }
      if (_entryDrafts.containsKey(entryId)) {
        await notifier.updateEntry(draft.toEntry(item.entry));
        _entryDrafts.remove(entryId);
      }
      for (final bullet in item.bullets) {
        final bulletId = bullet.id;
        if (bulletId == null || !_bulletDrafts.containsKey(bulletId)) {
          continue;
        }
        final content = _bulletDrafts.remove(bulletId)!.trim();
        if (content.isEmpty) {
          await notifier.deleteBullet(bulletId);
        } else if (content != bullet.content) {
          await notifier.updateBullet(bullet.copyWith(content: content));
        }
      }
    }
  }

  /// System back, app bar back and the Back button all come here.
  Future<void> _handleBack() async {
    final data = ref.read(resumeEditorProvider(widget.resumeId)).asData?.value;
    if (_isSaving) {
      return;
    }
    if (data == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _isSaving = true);
    var saved = false;
    try {
      await _saveCurrentStep(data);
      saved = true;
    } catch (error) {
      if (mounted) {
        final discard = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Discard changes?'),
            content: Text('This step could not be saved. $error'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Discard'),
              ),
            ],
          ),
        );
        saved = discard == true;
        if (saved) {
          _entryDrafts.clear();
          _bulletDrafts.clear();
        }
      }
    }
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    if (!saved) {
      return;
    }
    if (!widget.returnOnSave && _currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _showError(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EditorStepper extends StatefulWidget {
  const _EditorStepper({
    required this.stepNames,
    required this.currentStep,
    required this.onStepSelected,
  });

  final List<String> stepNames;
  final int currentStep;
  final ValueChanged<int> onStepSelected;

  @override
  State<_EditorStepper> createState() => _EditorStepperState();
}

class _EditorStepperState extends State<_EditorStepper> {
  static const _icons = [
    Icons.person_outline,
    Icons.school_outlined,
    Icons.work_outline,
    Icons.star_outline,
    Icons.info_outline,
  ];

  final _selectedKey = GlobalKey();

  @override
  void didUpdateWidget(_EditorStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep == widget.currentStep) return;
    // Keeps the selected step in view when there are many sections.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = _selectedKey.currentContext;
      if (mounted && selected != null) {
        Scrollable.ensureVisible(
          selected,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  /// The narrowest a step can be and still be easy to tap.
  static const _minSlot = 36.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = widget.stepNames.length;
        // Steps share the width evenly, so none is cut at an edge. Only a
        // long list of custom sections scrolls.
        final share = constraints.maxWidth / count;
        final slot = share < _minSlot ? _minSlot : share;
        final row = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: slot,
                child: Center(child: _step(i)),
              ),
          ],
        );
        return share < _minSlot
            ? SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: row,
        )
            : row;
      },
    );
  }

  /// A round icon. The section name is shown as the heading below the bar.
  Widget _step(int index) {
    final name = widget.stepNames[index];
    final selected = index == widget.currentStep;
    final done = index < widget.currentStep;

    return Tooltip(
      key: selected ? _selectedKey : null,
      message: name,
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          key: ValueKey('editor-step-${name.toLowerCase()}'),
          customBorder: const CircleBorder(),
          onTap: () => widget.onStepSelected(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : AppColors.raisedSurface,
              border: Border.all(
                color: selected || done
                    ? AppColors.primary
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Icon(
              index < _icons.length ? _icons[index] : Icons.notes,
              size: 18,
              color: selected
                  ? AppColors.background
                  : done
                  ? AppColors.primary
                  : AppColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionManagerDialog extends ConsumerStatefulWidget {
  const _SectionManagerDialog({required this.resumeId});

  final int resumeId;

  @override
  ConsumerState<_SectionManagerDialog> createState() =>
      _SectionManagerDialogState();
}

class _SectionManagerDialogState extends ConsumerState<_SectionManagerDialog> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final editor = ref.watch(resumeEditorProvider(widget.resumeId));
    final listHeight = (MediaQuery.sizeOf(context).height * 0.42)
        .clamp(160.0, 340.0)
        .toDouble();
    return AlertDialog(
      scrollable: true,
      title: const Text('Manage sections'),
      content: SizedBox(
        width: 420,
        child: editor.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, stackTrace) => Text(
            'Could not load sections: $error',
            style: const TextStyle(color: AppColors.aiAccent),
          ),
          data: (data) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Drag to reorder. Custom sections with entries must be emptied before deletion.',
                style: TextStyle(color: AppColors.secondaryText),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.aiAccent),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                height: listHeight,
                child: ReorderableListView.builder(
                  key: const ValueKey('resume_section_order_list'),
                  itemCount: data.sections.length,
                  padding: const EdgeInsets.only(bottom: 48),
                  onReorder: (oldIndex, newIndex) {
                    final sections = List.of(data.sections);
                    if (newIndex > oldIndex) {
                      newIndex--;
                    }
                    final section = sections.removeAt(oldIndex);
                    sections.insert(newIndex, section);
                    _saveOrder(
                      sections
                          .map((item) => item.section.id!)
                          .toList(growable: false),
                    );
                  },
                  itemBuilder: (context, index) {
                    final item = data.sections[index];
                    final section = item.section;
                    final isCustom = section.type == 'custom';
                    final id = section.id;
                    return ListTile(
                      key: ValueKey('section-order-$id'),
                      dense: true,
                      title: Text(
                        section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${isCustom ? 'Custom' : 'Built-in'} · '
                            '${item.entries.length} entries',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: const Icon(
                          Icons.drag_handle,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      trailing: section.type != 'personal'
                          ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: ValueKey('rename-section-$id'),
                            tooltip: 'Rename ${section.title}',
                            onPressed: () =>
                                _renameSection(id!, section.title),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          if (isCustom)
                            IconButton(
                              key: ValueKey('delete-section-$id'),
                              tooltip: item.entries.isEmpty
                                  ? 'Delete ${section.title}'
                                  : 'Remove entries before deleting',
                              onPressed: item.entries.isEmpty
                                  ? () => _deleteSection(id!)
                                  : null,
                              icon: const Icon(Icons.delete_outline),
                            ),
                        ],
                      )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          key: const ValueKey('add_custom_section'),
          onPressed: _addSection,
          icon: const Icon(Icons.add),
          label: const Text('Add custom section'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Future<String?> _askForTitle({
    required String heading,
    String initialValue = '',
  }) async {
    return showDialog<String>(
      context: context,
      builder: (_) =>
          _SectionTitleDialog(heading: heading, initialValue: initialValue),
    );
  }

  Future<void> _addSection() async {
    final title = await _askForTitle(heading: 'Add custom section');
    if (title == null || !mounted) {
      return;
    }
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .addSection(title);
      if (mounted) {
        setState(() => _error = null);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not add section: $error');
      }
    }
  }

  Future<void> _renameSection(int sectionId, String currentTitle) async {
    final title = await _askForTitle(
      heading: 'Rename section',
      initialValue: currentTitle,
    );
    if (title == null || !mounted) {
      return;
    }
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .renameSection(sectionId, title);
      if (mounted) {
        setState(() => _error = null);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not rename section: $error');
      }
    }
  }

  Future<void> _deleteSection(int sectionId) async {
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .deleteSection(sectionId);
      if (mounted) {
        setState(() => _error = null);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not delete section: $error');
      }
    }
  }

  Future<void> _saveOrder(List<int> sectionIds) async {
    try {
      await ref
          .read(resumeEditorProvider(widget.resumeId).notifier)
          .reorderSections(sectionIds);
      if (mounted) {
        setState(() => _error = null);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not reorder sections: $error');
      }
    }
  }
}

class _SectionTitleDialog extends StatefulWidget {
  const _SectionTitleDialog({
    required this.heading,
    required this.initialValue,
  });

  final String heading;
  final String initialValue;

  @override
  State<_SectionTitleDialog> createState() => _SectionTitleDialogState();
}

class _SectionTitleDialogState extends State<_SectionTitleDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.heading),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Section title'),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) {
            Navigator.of(context).pop(value.trim());
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_controller.text.trim().isNotEmpty) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    // One compact line, to leave the screen to the fields. The description
    // is still read out by screen readers.
    return Semantics(
      header: true,
      hint: description,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: AppColors.primaryText,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyEntries extends StatelessWidget {
  const _EmptyEntries({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.secondaryText),
      ),
    );
  }
}

class _EducationGapBanner extends StatelessWidget {
  const _EducationGapBanner({required this.warnings});

  final List<EducationGapWarning> warnings;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('education_gap_warnings'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x1FC2410C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.teal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final warning in warnings) ...[
            if (warning != warnings.first) const SizedBox(height: 10),
            Text(
              warning.message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              warning.hint,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.secondaryText),
            ),
          ],
        ],
      ),
    );
  }
}

class _MissingSection extends StatelessWidget {
  const _MissingSection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$title section is unavailable. Try reloading this resume.',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.secondaryText),
      ),
    );
  }
}

class _EntryEditorCard extends StatefulWidget {
  const _EntryEditorCard({
    required this.item,
    required this.sectionType,
    required this.entryTitleLabel,
    required this.entrySubtitleLabel,
    required this.showBullets,
    required this.showCurrentToggle,
    required this.showSmartPhrases,
    required this.initialDraft,
    required this.initialBulletDrafts,
    required this.onDraftChanged,
    required this.onBulletChanged,
    required this.onAddBullet,
    required this.onDeleteBullet,
    required this.onDelete,
    required this.onSmartPhrases,
    required this.onReplacePlaceholder,
    super.key,
  });

  final ResumeEditorEntry item;
  final String sectionType;
  final String entryTitleLabel;
  final String entrySubtitleLabel;
  final bool showBullets;
  final bool showCurrentToggle;
  final bool showSmartPhrases;
  final _EntryDraft initialDraft;
  final Map<int, String> initialBulletDrafts;
  final ValueChanged<_EntryDraft> onDraftChanged;
  final void Function(int bulletId, String content) onBulletChanged;
  final Future<void> Function(int entryId, String content) onAddBullet;
  final Future<void> Function(int bulletId) onDeleteBullet;
  final VoidCallback onDelete;
  final VoidCallback onSmartPhrases;
  final Future<String?> Function(String content) onReplacePlaceholder;

  @override
  State<_EntryEditorCard> createState() => _EntryEditorCardState();
}

class _EntryEditorCardState extends State<_EntryEditorCard> {
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _locationController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  final TextEditingController _newBulletController = TextEditingController();
  final Map<int, TextEditingController> _bulletControllers = {};
  bool _isCurrent = false;
  String? _dateOrderError;
  String? _dateOrderInfo;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialDraft.title);
    _subtitleController = TextEditingController(
      text: widget.initialDraft.subtitle ?? '',
    );
    _locationController = TextEditingController(
      text: widget.initialDraft.location ?? '',
    );
    _startDateController = TextEditingController(
      text: _formatEntryDate(widget.initialDraft.startDate),
    );
    _endDateController = TextEditingController(
      text: _formatEntryDate(widget.initialDraft.endDate),
    );
    _isCurrent = widget.initialDraft.isCurrent;
    _dateOrderError = _dateOrderErrorForCurrentValues();
  }

  @override
  void didUpdateWidget(covariant _EntryEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.entry.id != widget.item.entry.id) {
      _syncControllers(widget.initialDraft);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _locationController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _newBulletController.dispose();
    for (final controller in _bulletControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entryId = widget.item.entry.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Text(
                  widget.sectionType == 'experience'
                      ? 'Experience entry'
                      : widget.sectionType == 'education'
                      ? 'Education entry'
                      : 'Extra entry',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete entry',
                onPressed: widget.onDelete,
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
          _entryField(
            widget.entryTitleLabel,
            _titleController,
            field: 'title',
            entryId: entryId,
          ),
          _entryField(
            widget.entrySubtitleLabel,
            _subtitleController,
            field: 'subtitle',
            entryId: entryId,
          ),
          _entryField(
            'Location',
            _locationController,
            field: 'location',
            entryId: entryId,
          ),
          Row(
            children: [
              Expanded(
                child: _entryField(
                  'Start date',
                  _startDateController,
                  field: 'startDate',
                  entryId: entryId,
                  hint: 'YYYY-MM',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _entryField(
                  'End date',
                  _endDateController,
                  field: 'endDate',
                  entryId: entryId,
                  hint: 'YYYY-MM',
                  enabled: !_isCurrent,
                ),
              ),
            ],
          ),
          if (widget.showCurrentToggle)
            SwitchListTile(
              key: const ValueKey('currently_work_here'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Currently work here'),
              value: _isCurrent,
              activeTrackColor: AppColors.primary,
              onChanged: (value) {
                setState(() {
                  _isCurrent = value;
                  if (value) {
                    _endDateController.clear();
                    _dateOrderError = null;
                    _dateOrderInfo = null;
                  }
                });
                _emitDraft();
              },
            ),
          if (widget.showBullets) ...[
            const SizedBox(height: 4),
            Text(
              widget.sectionType == 'experience'
                  ? 'Description / Bullets'
                  : 'Details',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 8),
            for (final bullet in widget.item.bullets) _bulletField(bullet),
            if (entryId != null) _newBulletInput(entryId),
            if (widget.showSmartPhrases)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('smart_phrases_button'),
                  onPressed: entryId == null ? null : widget.onSmartPhrases,
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Smart phrases'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.aiAccent,
                    backgroundColor: const Color(0x22FF7A66),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _entryField(
      String label,
      TextEditingController controller, {
        required String field,
        required int? entryId,
        String? hint,
        bool enabled = true,
      }) {
    final isDate = field == 'startDate' || field == 'endDate';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: ValueKey('entry-${entryId ?? 'new'}-$field'),
        controller: controller,
        enabled: enabled,
        readOnly: isDate,
        onTap: isDate && enabled ? () => _pickDate(field, controller) : null,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: field == 'endDate' ? _dateOrderError : null,
          helperText: field == 'endDate' ? _dateOrderInfo : null,
          suffixIcon: isDate
              ? const Icon(Icons.calendar_today_outlined, size: 18)
              : null,
        ),
        onChanged: isDate ? null : (_) => _emitDraft(),
      ),
    );
  }

  Future<void> _pickDate(String field, TextEditingController controller) async {
    if (field == 'endDate' && _isCurrent) {
      return;
    }
    final now = DateTime(DateTime.now().year, DateTime.now().month);
    final isEnd = field == 'endDate';
    final start = isEnd ? _parseStoredDate(_startDateController.text) : null;
    final first = start ?? DateTime(1950);
    var last = isEnd && widget.sectionType != 'experience'
        ? DateTime(now.year + 8, 12)
        : now;
    if (last.isBefore(first)) {
      last = first;
    }
    final result = await showMonthYearPicker(
      context: context,
      title: isEnd ? 'Select end date' : 'Select start date',
      initialDate: _parseStoredDate(controller.text) ?? now,
      firstDate: first,
      lastDate: last,
    );
    if (result == null || !mounted) {
      return;
    }
    final selected = result.date;
    final previousEndDate = _parseStoredDate(_endDateController.text);
    setState(() {
      controller.text = selected == null
          ? ''
          : '${_monthNames[selected.month - 1]} ${selected.year}';
      _dateOrderInfo = null;
      if (!isEnd &&
          selected != null &&
          previousEndDate != null &&
          previousEndDate.isBefore(selected)) {
        _endDateController.clear();
        _dateOrderInfo =
        'End date cleared because it was before the new start date.';
      }
      _dateOrderError = _dateOrderErrorForCurrentValues();
    });
    _emitDraft();
  }

  Widget _bulletField(Bullet bullet) {
    final id = bullet.id;
    if (id == null) {
      return const SizedBox.shrink();
    }
    final controller = _bulletControllers.putIfAbsent(
      id,
          () => TextEditingController(
        text: widget.initialBulletDrafts[id] ?? bullet.content,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: ValueKey('bullet-field-$id'),
                  controller: controller,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Describe the impact',
                  ),
                  onChanged: (value) => widget.onBulletChanged(id, value),
                ),
              ),
              if (BracketPlaceholderFinder.containsPlaceholder(controller.text))
                IconButton(
                  key: ValueKey('replace-placeholder-$id'),
                  tooltip: 'Replace placeholder from Smart Phrases',
                  onPressed: () async {
                    final replacement = await widget.onReplacePlaceholder(
                      controller.text,
                    );
                    if (replacement == null || !mounted) {
                      return;
                    }
                    controller.value = TextEditingValue(
                      text: replacement,
                      selection: TextSelection.collapsed(
                        offset: replacement.length,
                      ),
                    );
                    widget.onBulletChanged(id, replacement);
                    setState(() {});
                  },
                  icon: const Icon(
                    Icons.auto_fix_high_outlined,
                    color: AppColors.aiAccent,
                    size: 20,
                  ),
                ),
              IconButton(
                tooltip: 'Delete bullet',
                onPressed: () => widget.onDeleteBullet(id),
                icon: const Icon(
                  Icons.remove_circle_outline,
                  color: AppColors.aiAccent,
                ),
              ),
            ],
          ),
          if (controller.text.trim().isNotEmpty)
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  key: ValueKey('rewrite-concise-$id'),
                  onPressed: () => _applyRewrite(
                    id,
                    controller,
                    BulletRewritePreset.concise,
                  ),
                  child: const Text('Concise'),
                ),
                TextButton(
                  key: ValueKey('rewrite-impact-$id'),
                  onPressed: () => _applyRewrite(
                    id,
                    controller,
                    BulletRewritePreset.impactFocused,
                  ),
                  child: const Text('Impact-focused'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _applyRewrite(
      int bulletId,
      TextEditingController controller,
      BulletRewritePreset preset,
      ) {
    final rewritten = rewriteBullet(controller.text, preset);
    controller.value = TextEditingValue(
      text: rewritten,
      selection: TextSelection.collapsed(offset: rewritten.length),
    );
    widget.onBulletChanged(bulletId, rewritten);
    setState(() {});
  }

  Widget _newBulletInput(int entryId) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: ValueKey('new-bullet-$entryId'),
              controller: _newBulletController,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Add a bullet'),
              onSubmitted: (_) => _submitBullet(entryId),
            ),
          ),
          IconButton(
            tooltip: 'Add bullet',
            onPressed: () => _submitBullet(entryId),
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitBullet(int entryId) async {
    final content = _newBulletController.text.trim();
    if (content.isEmpty) {
      return;
    }
    await widget.onAddBullet(entryId, content);
    if (mounted) {
      _newBulletController.clear();
    }
  }

  void _emitDraft() {
    widget.onDraftChanged(
      _EntryDraft(
        title: _titleController.text,
        subtitle: _nullable(_subtitleController.text),
        location: _nullable(_locationController.text),
        startDate: _dateForStorage(_startDateController.text),
        endDate: _isCurrent ? null : _dateForStorage(_endDateController.text),
        isCurrent: _isCurrent,
      ),
    );
  }

  void _syncControllers(_EntryDraft draft) {
    _titleController.text = draft.title;
    _subtitleController.text = draft.subtitle ?? '';
    _locationController.text = draft.location ?? '';
    _startDateController.text = _formatDateForDisplay(draft.startDate);
    _endDateController.text = _formatDateForDisplay(draft.endDate);
    _isCurrent = draft.isCurrent;
    _dateOrderError = _dateOrderErrorForCurrentValues();
    _dateOrderInfo = null;
  }

  String? _dateOrderErrorForCurrentValues() {
    if (_isCurrent) {
      return null;
    }
    final startDate = _parseStoredDate(_startDateController.text);
    final endDate = _parseStoredDate(_endDateController.text);
    return startDate != null && endDate != null && endDate.isBefore(startDate)
        ? 'End date cannot be before the start date.'
        : null;
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  DateTime? _parseStoredDate(String value) => ResumeDateFormat.parse(value);

  String? _dateForStorage(String value) {
    final date = _parseStoredDate(value);
    if (date == null) {
      return _nullable(value);
    }
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  String _formatDateForDisplay(String? value) {
    return ResumeDateFormat.format(value) ?? '';
  }
}

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatEntryDate(String? value) => ResumeDateFormat.format(value) ?? '';

class _EntryDraft {
  const _EntryDraft({
    required this.title,
    required this.subtitle,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.isCurrent,
  });

  factory _EntryDraft.fromEntry(Entry entry) {
    return _EntryDraft(
      title: entry.title,
      subtitle: entry.subtitle,
      location: entry.location,
      startDate: entry.startDate,
      endDate: entry.endDate,
      isCurrent: entry.isCurrent,
    );
  }

  final String title;
  final String? subtitle;
  final String? location;
  final String? startDate;
  final String? endDate;
  final bool isCurrent;

  bool get hasValidDateOrder {
    final startValue = startDate;
    final endValue = endDate;
    if (isCurrent || startValue == null || endValue == null) {
      return true;
    }
    final start =
        DateTime.tryParse(startValue) ?? DateTime.tryParse('$startValue-01');
    final end =
        DateTime.tryParse(endValue) ?? DateTime.tryParse('$endValue-01');
    if (start == null || end == null) {
      return true;
    }
    return !end.isBefore(start);
  }

  Entry toEntry(Entry original) {
    return original.copyWith(
      title: title.trim(),
      subtitle: subtitle,
      location: location,
      startDate: startDate,
      endDate: endDate,
      isCurrent: isCurrent,
    );
  }
}

class _EditorBottomBar extends StatelessWidget {
  const _EditorBottomBar({
    required this.isSaving,
    required this.onBack,
    required this.onContinue,
    required this.continueLabel,
  });

  final String continueLabel;
  final bool isSaving;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 20, 12),
        child: Row(
          children: [
            TextButton.icon(
              onPressed: isSaving ? null : onBack,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.secondaryText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: isSaving ? null : onContinue,
                child: isSaving
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.background,
                  ),
                )
                    : Text(continueLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorLoadError extends StatelessWidget {
  const _EditorLoadError({required this.error, required this.onRetry});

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
            const Icon(
              Icons.error_outline,
              color: AppColors.aiAccent,
              size: 36,
            ),
            const SizedBox(height: 12),
            const Text(
              'Could not load this resume.',
              style: TextStyle(color: AppColors.primaryText),
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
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