import '../../../domain/models/entry.dart';
import '../../../domain/models/resume_date_format.dart';

enum EducationGapWarningKind { invertedRange, overlap, longGap }

class EducationGapWarning {
  const EducationGapWarning({
    required this.kind,
    required this.message,
    required this.hint,
  });

  final EducationGapWarningKind kind;
  final String message;
  final String hint;
}

List<EducationGapWarning> analyzeEducationGaps(
  Iterable<Entry> entries, {
  int gapThresholdMonths = 24,
  DateTime? now,
}) {
  final warnings = <EducationGapWarning>[];
  final ranges = <_EducationRange>[];
  final today = now ?? DateTime.now();

  for (final entry in entries) {
    final start = ResumeDateFormat.parse(entry.startDate);
    final savedEnd = entry.isCurrent
        ? null
        : ResumeDateFormat.parse(entry.endDate);
    if (start != null && savedEnd != null && savedEnd.isBefore(start)) {
      warnings.add(
        EducationGapWarning(
          kind: EducationGapWarningKind.invertedRange,
          message: 'Check the education dates for ${_entryName(entry)}.',
          hint: 'An end date should be the same month or later than its start.',
        ),
      );
      continue;
    }
    if (start == null) {
      continue;
    }
    final end = savedEnd ?? (entry.isCurrent ? today : null);
    if (end != null) {
      ranges.add(_EducationRange(entry: entry, start: start, end: end));
    }
  }

  ranges.sort((first, second) {
    final dateOrder = first.start.compareTo(second.start);
    if (dateOrder != 0) {
      return dateOrder;
    }
    return first.entry.sortOrder.compareTo(second.entry.sortOrder);
  });

  if (ranges.isEmpty) {
    return List.unmodifiable(warnings);
  }

  var previous = ranges.first;
  var previousEnd = previous.end;
  for (final current in ranges.skip(1)) {
    if (current.start.isBefore(previousEnd)) {
      warnings.add(
        EducationGapWarning(
          kind: EducationGapWarningKind.overlap,
          message:
              '${_entryName(previous.entry)} overlaps with '
              '${_entryName(current.entry)}.',
          hint: 'Check the dates; overlapping study can also be intentional.',
        ),
      );
    } else {
      final gapMonths =
          (current.start.year - previousEnd.year) * 12 +
          current.start.month -
          previousEnd.month;
      if (gapMonths > gapThresholdMonths) {
        final years = (gapMonths / 12).floor();
        warnings.add(
          EducationGapWarning(
            kind: EducationGapWarningKind.longGap,
            message:
                'There is a $years-year gap before ${_entryName(current.entry)}.',
            hint: 'Optional: add a short note if you want to explain this gap.',
          ),
        );
      }
    }
    if (current.end.isAfter(previousEnd)) {
      previousEnd = current.end;
      previous = current;
    }
  }

  return List.unmodifiable(warnings);
}

String _entryName(Entry entry) {
  final name = entry.title.trim();
  return name.isEmpty ? 'an education entry' : name;
}

class _EducationRange {
  const _EducationRange({
    required this.entry,
    required this.start,
    required this.end,
  });

  final Entry entry;
  final DateTime start;
  final DateTime end;
}
