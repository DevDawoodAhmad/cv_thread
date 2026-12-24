import 'package:cv_thread/domain/models/bullet.dart';
import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/domain/models/resume.dart';
import 'package:cv_thread/domain/models/resume_editor_data.dart';
import 'package:cv_thread/domain/models/section.dart';
import 'package:cv_thread/features/editor/data/role_recommendations.dart';
import 'package:cv_thread/features/export/services/bracket_placeholder_finder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'role and selected skills shape optional links without overgeneralizing',
    () {
      final software = recommendRoleAndSkills(
        targetRole: 'Mobile Software Developer',
        selectedSkills: const ['Flutter', 'Dart'],
      );
      expect(
        software.linkLabels,
        containsAll(['GitHub', 'LinkedIn', 'Portfolio']),
      );

      final computerScience = recommendRoleAndSkills(
        targetRole: 'CS',
        selectedSkills: const [],
      );
      expect(computerScience.category, 'CS / Mobile / Software');

      final electrical = recommendRoleAndSkills(
        targetRole: 'Electrical Engineer',
        selectedSkills: const ['CAD', 'Circuit design'],
      );
      expect(electrical.linkLabels, contains('LinkedIn'));
      expect(electrical.linkLabels, contains('Lab / CAD Portfolio'));
      expect(electrical.linkLabels, isNot(contains('GitHub')));
    },
  );

  test('unknown roles fall back to general suggestions', () {
    final recommendation = recommendRoleAndSkills(
      targetRole: 'Other',
      selectedSkills: const [],
    );

    expect(recommendation.category, 'Operations / General');
    expect(recommendation.linkLabels, isNot(contains('GitHub')));
  });

  test('detects unfilled bracket tokens and can replace one from a phrase', () {
    final personal = Section(
      id: 1,
      resumeId: 1,
      type: 'experience',
      title: 'Experience',
      sortOrder: 0,
      isVisible: true,
    );
    final report = const BracketPlaceholderFinder().find(
      ResumeEditorData(
        resume: const Resume(
          id: 1,
          title: 'Resume',
          templateId: 'ats_clean',
          accentColor: '#0E9488',
          headingFont: 'Inter',
          bodyFont: 'Inter',
          updatedAt: '2026-01-01',
          createdAt: '2026-01-01',
        ),
        sections: [
          ResumeEditorSection(
            section: personal,
            entries: [
              ResumeEditorEntry(
                entry: Entry(
                  id: 2,
                  sectionId: 1,
                  title: 'Engineer',
                  sortOrder: 0,
                  isCurrent: false,
                ),
                bullets: [
                  Bullet(
                    id: 3,
                    entryId: 2,
                    content: 'Improved throughput by [X%] in [hours].',
                    sortOrder: 0,
                  ),
                  Bullet(
                    id: 4,
                    entryId: 2,
                    content: 'Tracked [metric] with a weekly report.',
                    sortOrder: 1,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    expect(report.map((item) => item.token), ['[X%]', '[hours]', '[metric]']);
    expect(
      BracketPlaceholderFinder.replaceFirst(
        'Improved throughput by [X%].',
        'reduced manual work',
      ),
      'Improved throughput by reduced manual work.',
    );
  });
}
