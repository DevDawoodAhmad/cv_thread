import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/features/import_export/resume_json_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const codec = ResumeJsonCodec();

  test('JSON backup round-trips custom sections and resume content', () async {
    final source = ResumeEditorData(
      resume: const Resume(
        id: 8,
        title: 'Systems Engineer',
        templateId: 'ats_clean',
        accentColor: '#1E3A5F',
        headingFont: 'Lora',
        bodyFont: 'Inter',
        updatedAt: '2026-12-24T00:00:00.000Z',
        createdAt: '2026-12-23T00:00:00.000Z',
      ),
      sections: [
        ResumeEditorSection(
          section: const Section(
            id: 1,
            resumeId: 8,
            type: 'custom',
            title: 'Publications',
            sortOrder: 0,
            isVisible: true,
          ),
          entries: [
            ResumeEditorEntry(
              entry: const Entry(
                id: 3,
                sectionId: 1,
                title: 'Offline data handling',
                subtitle: 'Research Lab',
                isCurrent: false,
                sortOrder: 0,
              ),
              bullets: const [
                Bullet(
                  id: 5,
                  entryId: 3,
                  content: 'Published a local-first study.',
                  sortOrder: 0,
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final json = await codec.encode(source);
    final imported = await codec.decode(json);

    expect(json, isNot(contains('"id"')));
    expect(imported.resume.title, source.resume.title);
    expect(imported.resume.templateId, 'ats_clean');
    expect(imported.sections.single.section.title, 'Publications');
    expect(
      imported.sections.single.entries.single.entry.title,
      'Offline data handling',
    );
    expect(
      imported.sections.single.entries.single.bullets.single.content,
      'Published a local-first study.',
    );
  });

  test('malformed structured JSON returns a clear validation error', () async {
    await expectLater(
      codec.decode('{"format":'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Invalid resume JSON'),
        ),
      ),
    );
  });

  test(
    'plain text parsing creates built-in and custom sections offline',
    () async {
      final imported = await codec.decode('''
Name: Alex Doe
Email: alex@example.test
Summary:
Built offline tools for students.
Experience
Mobile Engineer | Example Co
- Shipped a local resume editor.
Skills
Flutter, Dart, SQLite
Projects
Local CV Builder
- Imported content without network calls.
''');

      expect(imported.resume.title, 'Alex Doe');
      expect(
        imported.sectionOf('personal')?.entries.single.entry.title,
        'Alex Doe',
      );
      expect(
        imported.sectionOf('experience')?.entries.single.entry.subtitle,
        'Example Co',
      );
      expect(
        imported.sectionOf('skills')?.entries.map((item) => item.entry.title),
        ['Flutter', 'Dart', 'SQLite'],
      );
      expect(
        imported.sections
            .where((section) => section.section.type == 'custom')
            .single
            .section
            .title,
        'Projects',
      );
    },
  );

  test('empty import input is rejected with a useful message', () async {
    await expectLater(
      codec.decode('   '),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Paste resume'),
        ),
      ),
    );
  });
}
