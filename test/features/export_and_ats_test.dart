import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cv_thread/core/theme/app_theme.dart';
import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/personal_details.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_date_format.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/domain/repositories/resume_editor_repository.dart';
import 'package:cv_thread/features/editor/presentation/editor_providers.dart';
import 'package:cv_thread/features/export/export_resume_screen.dart';
import 'package:cv_thread/features/export/services/cover_letter_pdf_generator.dart';
import 'package:cv_thread/features/export/services/resume_pdf_generator.dart';
import 'package:cv_thread/features/export/services/resume_docx_generator.dart';
import 'package:cv_thread/features/smart_phrases/ats_checker_screen.dart';
import 'package:cv_thread/features/smart_phrases/services/ats_checker.dart';
import 'package:cv_thread/features/smart_phrases/smart_tools_screen.dart';
import 'package:cv_thread/features/templates/template_catalog.dart';
import 'package:cv_thread/features/resumes_list/presentation/resumes_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _resumeId = 91;

void main() {
  test('PDF retains non-empty built-in, extra, and custom sections', () async {
    final source = _completeResume();
    final customSection = Section(
      id: 6,
      resumeId: _resumeId,
      type: 'custom',
      title: 'Volunteer Work',
      sortOrder: 5,
      isVisible: true,
    );
    final document = ResumeEditorData(
      resume: source.resume,
      sections: [
        ...source.sections,
        ResumeEditorSection(
          section: customSection,
          entries: [
            ResumeEditorEntry(
              entry: Entry(
                id: 7,
                sectionId: 6,
                title: 'Community Mentor',
                isCurrent: false,
                sortOrder: 0,
              ),
              bullets: const [
                Bullet(
                  id: 7,
                  entryId: 7,
                  content: 'Mentored twenty students in software engineering.',
                  sortOrder: 0,
                ),
              ],
            ),
          ],
        ),
      ],
    );
    final pdf = await const ResumePdfGenerator(
      useBundledFonts: false,
    ).buildPdf(document);
    final renderedText = _extractCompressedPdfText(pdf);

    for (final expectedText in [
      'Ada',
      'Software',
      'Builds',
      'reliable',
      'Senior',
      'Engineer',
      'BSc',
      'Computer',
      'Science',
      'Dart',
      'Flutter',
      'Analytics',
      'Platform',
      'VOLUNTEER',
      'WORK',
      'Community',
      'Mentor',
      'Mentored',
      'students',
    ]) {
      expect(renderedText, contains(expectedText), reason: expectedText);
    }

    final docx = await const ResumeDocxGenerator().buildDocx(document);
    final archive = ZipDecoder().decodeBytes(docx);
    final xml = utf8.decode(
      archive.findFile('word/document.xml')!.content as List<int>,
    );
    expect(xml, contains('VOLUNTEER WORK'));
    expect(xml, contains('Mentored twenty students'));
  });

  test('builds a cover letter PDF locally with a sanitized filename', () async {
    final generator = const CoverLetterPdfGenerator();
    final bytes = await generator.buildPdf(
      name: 'Ada Lovelace',
      role: 'Systems Engineer',
      recipient: 'Dear Hiring Manager,',
      body: 'I am interested in the role.\n\nI bring relevant experience.',
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(
      CoverLetterPdfGenerator.sanitizeFilename('Ada / Lovelace.pdf'),
      'Ada_Lovelace',
    );
  });

  test(
    'builds a selectable-text A4 PDF from the saved resume hierarchy',
        () async {
      final bytes = await const ResumePdfGenerator().buildPdf(
        _completeResume(),
      );
      expect(bytes, isA<Uint8List>());
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    },
  );

  test(
    'long CV exports retain later content across PDF pages and DOCX tables',
        () async {
      final source = _completeResume();
      final experience = source.sectionOf('experience')!;
      final longExperience = ResumeEditorSection(
        section: experience.section,
        entries: [
          for (var index = 0; index < 36; index++)
            ResumeEditorEntry(
              entry: Entry(
                id: 100 + index,
                sectionId: experience.section.id!,
                title: 'Systems Engineering Role $index',
                subtitle: 'Research and Development Group $index',
                isCurrent: false,
                startDate: '2021-01',
                endDate: '2022-01',
                sortOrder: index,
              ),
              bullets: [
                for (var bulletIndex = 0; bulletIndex < 3; bulletIndex++)
                  Bullet(
                    id: 1000 + index * 3 + bulletIndex,
                    entryId: 100 + index,
                    content:
                    'Delivered reliable offline-first tools for complex '
                        'workflows, improving team throughput by ${index + 1}%.',
                    sortOrder: bulletIndex,
                  ),
              ],
            ),
        ],
      );
      final longDocument = ResumeEditorData(
        resume: source.resume,
        sections: [
          for (final section in source.sections)
            if (section.section.type == 'experience')
              longExperience
            else
              section,
        ],
      );

      final pdf = await const ResumePdfGenerator().buildPdf(longDocument);
      final pdfSource = latin1.decode(pdf);
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(pdfSource).length,
        greaterThan(1),
      );

      final docx = await const ResumeDocxGenerator().buildDocx(longDocument);
      final archive = ZipDecoder().decodeBytes(docx);
      final documentXml = utf8.decode(
        archive.findFile('word/document.xml')!.content as List<int>,
      );
      expect(documentXml, contains('Systems Engineering Role 35'));
      expect(documentXml, contains('<w:tbl>'));
      expect(documentXml, contains('SKILLS'));
    },
  );

  test('builds a valid OpenXML Word archive from the saved resume', () async {
    final bytes = await const ResumeDocxGenerator().buildDocx(
      _completeResume(),
    );

    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(2)), 'PK');
    final files = ZipDecoder().decodeBytes(bytes).files;
    expect(
      files.map((file) => file.name),
      containsAll(['[Content_Types].xml', '_rels/.rels', 'word/document.xml']),
    );
  });

  test('builds supported layouts with an invalid accent fallback', () async {
    for (final template in cvTemplateOptions) {
      final source = _completeResume();
      final document = ResumeEditorData(
        resume: source.resume.copyWith(
          templateId: template.id,
          accentColor: 'not-a-color',
        ),
        sections: source.sections,
      );
      final bytes = await const ResumePdfGenerator().buildPdf(document);

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-', reason: template.id);
      final docx = await const ResumeDocxGenerator().buildDocx(document);
      final files = ZipDecoder().decodeBytes(docx).files;
      expect(
        files.map((file) => file.name),
        contains('word/document.xml'),
        reason: template.id,
      );
    }
  });

  test('Timeline and Photo Header styles reach PDF and DOCX exports', () async {
    final source = _completeResume();
    final timeline = ResumeEditorData(
      resume: source.resume.copyWith(templateId: 'timeline'),
      sections: source.sections,
    );
    final photoHeader = ResumeEditorData(
      resume: source.resume.copyWith(templateId: 'photo_header'),
      sections: source.sections,
    );
    final pdfGenerator = const ResumePdfGenerator();
    final timelinePdf = await pdfGenerator.buildPdf(timeline);
    final photoHeaderPdf = await pdfGenerator.buildPdf(photoHeader);
    expect(timelinePdf, isNot(equals(photoHeaderPdf)));

    final timelineDocx = await const ResumeDocxGenerator().buildDocx(timeline);
    final photoHeaderDocx = await const ResumeDocxGenerator().buildDocx(
      photoHeader,
    );
    String documentXml(Uint8List bytes) {
      final file = ZipDecoder()
          .decodeBytes(bytes)
          .files
          .singleWhere((file) => file.name == 'word/document.xml');
      return utf8.decode(file.content as List<int>);
    }

    expect(documentXml(timelineDocx), contains('●  Senior Engineer'));
    expect(documentXml(timelineDocx), contains('<w:left'));
    expect(documentXml(photoHeaderDocx), contains('<w:shd w:fill="0E9488"/>'));
  });

  test('sanitizes PDF filenames for local save and share actions', () {
    expect(
      ResumePdfGenerator.sanitizeFilename('../Jane / Doe?.pdf'),
      'Jane_Doe',
    );
    expect(ResumePdfGenerator.sanitizeFilename('   '), 'resume');
    expect(ResumePdfGenerator.sanitizeFilename('Ada.pdf.pdf'), 'Ada');
    expect(ResumeDocxGenerator.sanitizeFilename('Ada.docx.docx'), 'Ada');
  });

  test('normalizes dates and lets current roles override end dates', () {
    expect(ResumeDateFormat.format('2024-01'), 'Jan 2024');
    expect(
      ResumeDateFormat.range(
        startDate: '2024-01',
        endDate: '2025-03',
        isCurrent: true,
      ),
      'Jan 2024 - Present',
    );
  });

  test(
    'template metadata identifies photo support and ATS no-photo layouts',
        () {
      final templates = {
        for (final template in cvTemplateOptions) template.id: template,
      };
      expect(templates, hasLength(20));
      expect(templates['photo_header']!.supportsPhoto, isTrue);
      expect(templates['modern']!.supportsPhoto, isTrue);
      expect(templates['ats_clean']!.supportsPhoto, isFalse);
      expect(templates['minimal']!.supportsPhoto, isFalse);
      expect(templates['timeline']!.label, 'Timeline');
      for (final template in cvTemplateOptions) {
        expect(
          cvTemplateLayoutId(template.id),
          isNotEmpty,
          reason: template.id,
        );
        expect(template.columnCount, anyOf(1, 2), reason: template.id);
      }
    },
  );

  test('empty entries and bullets are pruned from export data', () async {
    final complete = _completeResume();
    final sections = [
      for (final section in complete.sections)
        if (section.section.type == 'experience')
          ResumeEditorSection(
            section: section.section,
            entries: [
              ...section.entries,
              ResumeEditorEntry(
                entry: Entry(
                  id: 90,
                  sectionId: section.section.id!,
                  title: ' ',
                  isCurrent: false,
                  sortOrder: 1,
                ),
                bullets: const [
                  Bullet(id: 90, entryId: 90, content: ' \t ', sortOrder: 0),
                ],
              ),
            ],
          )
        else
          section,
    ];
    final source = ResumeEditorData(
      resume: complete.resume,
      sections: sections,
    );

    expect(source.sectionOf('experience')!.entries, hasLength(2));
    expect(source.forOutput.sectionOf('experience')!.entries, hasLength(1));
    expect(
      source.forOutput.sectionOf('experience')!.entries.single.bullets,
      hasLength(2),
    );
    final docx = await const ResumeDocxGenerator().buildDocx(source);
    String xmlFor(Uint8List bytes) {
      final file = ZipDecoder()
          .decodeBytes(bytes)
          .files
          .singleWhere((file) => file.name == 'word/document.xml');
      return utf8.decode(file.content as List<int>);
    }

    final cleanDocx = await const ResumeDocxGenerator().buildDocx(complete);
    expect(xmlFor(docx), xmlFor(cleanDocx));
  });

  test('complete resume scores higher and missing content is actionable', () {
    const checker = AtsChecker();
    final completeReport = checker.evaluate(_completeResume());
    final minimalReport = checker.evaluate(_minimalResume());

    expect(completeReport.score, greaterThan(minimalReport.score));
    expect(completeReport.score, completeReport.maximumScore);
    expect(
      completeReport.checks.fold<int>(
        0,
            (total, check) => total + check.points,
      ),
      completeReport.score,
    );
    expect(
      completeReport.checks.fold<int>(
        0,
            (total, check) => total + check.maximumPoints,
      ),
      completeReport.maximumScore,
    );
    expect(completeReport.maximumScore, 100);
    expect(
      minimalReport.suggestions.map((check) => check.title),
      containsAll([
        'Experience section',
        'Education section',
        'Skills section',
        'Quantified impact',
      ]),
    );
    expect(
      minimalReport.suggestions
          .firstWhere((check) => check.title == 'Quantified impact')
          .suggestion,
      contains('number'),
    );
  });

  testWidgets('Tools ATS card opens the offline saved-resume checklist', (
      tester,
      ) async {
    final resume = _completeResume().resume;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumesListProvider.overrideWith(
                () => _MemoryResumesListNotifier([resume]),
          ),
          resumeEditorRepositoryProvider.overrideWith(
                (ref) async => _MemoryResumeEditorRepository(_completeResume()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const SmartToolsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ATS Checker'));
    await tester.pumpAndSettle();

    expect(find.byType(AtsCheckerScreen), findsOneWidget);
    expect(find.text('ATS Checklist'), findsOneWidget);
    expect(find.text('ATS readiness'), findsOneWidget);
    expect(find.text('Quantified impact'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Export screen sanitizes its filename and opens its ATS link', (
      tester,
      ) async {
    final document = _completeResume();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumesListProvider.overrideWith(
                () => _MemoryResumesListNotifier([document.resume]),
          ),
          resumeEditorRepositoryProvider.overrideWith(
                (ref) async => _MemoryResumeEditorRepository(document),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const ExportResumeScreen(resumeId: _resumeId),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your CV is ready'), findsOneWidget);
    expect(find.text('Export Word (.docx)'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('export_filename')))
          .initialValue,
      'Ada_Lovelace_CV',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('export_ats_banner')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('export_ats_banner')));
    await tester.pumpAndSettle();

    expect(find.byType(AtsCheckerScreen), findsOneWidget);
    expect(find.text('ATS Checklist'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

String _extractCompressedPdfText(Uint8List bytes) {
  final source = latin1.decode(bytes, allowInvalid: true);
  final output = StringBuffer();
  for (final match in RegExp(r'stream\r?\n').allMatches(source)) {
    final end = source.indexOf('endstream', match.end);
    if (end < 0) {
      continue;
    }
    final compressed = source
        .substring(match.end, end)
        .replaceFirst(RegExp(r'\r?\n$'), '');
    try {
      output.write(
        latin1.decode(
          io.ZLibDecoder().convert(latin1.encode(compressed)),
          allowInvalid: true,
        ),
      );
    } on FormatException {
      continue;
    }
  }
  return output.toString();
}

ResumeEditorData _completeResume() {
  final resume = const Resume(
    id: _resumeId,
    title: 'Ada Lovelace CV',
    templateId: 'modern',
    accentColor: '#0E9488',
    headingFont: 'Lora',
    bodyFont: 'Inter',
    updatedAt: '2026-12-24T00:00:00.000Z',
    createdAt: '2026-12-24T00:00:00.000Z',
  );
  final sections = [
    Section(
      id: 1,
      resumeId: _resumeId,
      type: 'personal',
      title: 'Personal',
      sortOrder: 0,
      isVisible: true,
    ),
    Section(
      id: 2,
      resumeId: _resumeId,
      type: 'experience',
      title: 'Experience',
      sortOrder: 1,
      isVisible: true,
    ),
    Section(
      id: 3,
      resumeId: _resumeId,
      type: 'education',
      title: 'Education',
      sortOrder: 2,
      isVisible: true,
    ),
    Section(
      id: 4,
      resumeId: _resumeId,
      type: 'skills',
      title: 'Skills',
      sortOrder: 3,
      isVisible: true,
    ),
    Section(
      id: 5,
      resumeId: _resumeId,
      type: 'extras',
      title: 'Projects',
      sortOrder: 4,
      isVisible: true,
    ),
  ];
  final personal = Entry(
    id: 1,
    sectionId: 1,
    title: 'Ada Lovelace',
    subtitle: 'Software Engineer',
    location: 'London, UK',
    isCurrent: false,
    sortOrder: 0,
  );
  final experience = Entry(
    id: 2,
    sectionId: 2,
    title: 'Senior Engineer',
    subtitle: 'Analytical Engines Ltd',
    location: 'London',
    startDate: '2022',
    isCurrent: true,
    sortOrder: 0,
  );
  final education = Entry(
    id: 3,
    sectionId: 3,
    title: 'BSc Computer Science',
    subtitle: 'University of London',
    isCurrent: false,
    sortOrder: 0,
  );
  final skills = Entry(
    id: 4,
    sectionId: 4,
    title: 'Dart and Flutter',
    isCurrent: false,
    sortOrder: 0,
  );
  final project = Entry(
    id: 5,
    sectionId: 5,
    title: 'Analytics Platform',
    isCurrent: false,
    sortOrder: 0,
  );

  return ResumeEditorData(
    resume: resume,
    sections: [
      ResumeEditorSection(
        section: sections[0],
        entries: [
          ResumeEditorEntry(
            entry: personal,
            bullets: const [
              Bullet(
                id: 1,
                entryId: 1,
                content: 'Email: ada@example.com',
                sortOrder: 0,
              ),
              Bullet(
                id: 2,
                entryId: 1,
                content: 'Phone: +44 20 1234 5678',
                sortOrder: 1,
              ),
              Bullet(
                id: 3,
                entryId: 1,
                content:
                'Summary: Builds reliable software for complex workflows.',
                sortOrder: 2,
              ),
            ],
          ),
        ],
      ),
      ResumeEditorSection(
        section: sections[1],
        entries: [
          ResumeEditorEntry(
            entry: experience,
            bullets: const [
              Bullet(
                id: 4,
                entryId: 2,
                content:
                'Built API services for 120,000 users and reduced latency by 35%.',
                sortOrder: 0,
              ),
              Bullet(
                id: 5,
                entryId: 2,
                content:
                'Led a team of six engineers to deliver reliable releases every month.',
                sortOrder: 1,
              ),
            ],
          ),
        ],
      ),
      ResumeEditorSection(
        section: sections[2],
        entries: [ResumeEditorEntry(entry: education, bullets: const [])],
      ),
      ResumeEditorSection(
        section: sections[3],
        entries: [ResumeEditorEntry(entry: skills, bullets: const [])],
      ),
      ResumeEditorSection(
        section: sections[4],
        entries: [
          ResumeEditorEntry(
            entry: project,
            bullets: const [
              Bullet(
                id: 6,
                entryId: 5,
                content: 'Automated reporting and saved 12 hours per week.',
                sortOrder: 0,
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

ResumeEditorData _minimalResume() {
  final complete = _completeResume();
  return ResumeEditorData(
    resume: complete.resume,
    sections: [
      for (final section in complete.sections)
        ResumeEditorSection(section: section.section, entries: const []),
    ],
  );
}

class _MemoryResumesListNotifier extends ResumesListNotifier {
  _MemoryResumesListNotifier(this.resumes);

  final List<Resume> resumes;

  @override
  Future<List<Resume>> build() async => resumes;
}

class _MemoryResumeEditorRepository implements ResumeEditorRepository {
  _MemoryResumeEditorRepository(this.data);

  final ResumeEditorData data;

  @override
  Future<ResumeEditorData> load(int resumeId) async => data;

  @override
  Future<Resume> updateResume(Resume resume) => throw UnimplementedError();

  @override
  Future<Entry> addEntry(Entry entry) => throw UnimplementedError();

  @override
  Future<Entry> updateEntry(Entry entry) => throw UnimplementedError();

  @override
  Future<void> deleteEntry(int entryId) => throw UnimplementedError();

  @override
  Future<Bullet> addBullet(Bullet bullet) => throw UnimplementedError();

  @override
  Future<Bullet> updateBullet(Bullet bullet) => throw UnimplementedError();

  @override
  Future<void> deleteBullet(int bulletId) => throw UnimplementedError();

  @override
  Future<void> savePersonalDetails(int resumeId, PersonalDetails details) =>
      throw UnimplementedError();

  @override
  Future<Section> addSection(int resumeId, String title) =>
      throw UnimplementedError();

  @override
  Future<Section> renameSection(int sectionId, String title) =>
      throw UnimplementedError();

  @override
  Future<void> deleteSection(int sectionId) => throw UnimplementedError();

  @override
  Future<void> reorderSections(int resumeId, List<int> sectionIds) =>
      throw UnimplementedError();
}
