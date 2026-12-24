import 'package:cv_thread/domain/models/entry.dart';
import 'package:cv_thread/features/editor/data/education_gap_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('flags inverted education dates', () {
    final warnings = analyzeEducationGaps([
      _entry('Diploma', '2024-01', '2023-12', 0),
    ]);

    expect(warnings, hasLength(1));
    expect(warnings.single.kind, EducationGapWarningKind.invertedRange);
  });

  test('flags overlapping ranges and multi-year gaps', () {
    final warnings = analyzeEducationGaps([
      _entry('First degree', '2018-01', '2020-06', 0),
      _entry('Second degree', '2019-01', '2021-06', 1),
      _entry('Third degree', '2024-01', '2025-01', 2),
    ]);

    expect(warnings.map((warning) => warning.kind), [
      EducationGapWarningKind.overlap,
      EducationGapWarningKind.longGap,
    ]);
    expect(warnings.last.hint, contains('Optional'));
  });
}

Entry _entry(String title, String startDate, String endDate, int sortOrder) {
  return Entry(
    sectionId: 2,
    title: title,
    startDate: startDate,
    endDate: endDate,
    isCurrent: false,
    sortOrder: sortOrder,
  );
}
