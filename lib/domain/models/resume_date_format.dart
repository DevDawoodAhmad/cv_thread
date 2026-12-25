class ResumeDateFormat {
  const ResumeDateFormat._();

  static const _months = [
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

  static String? format(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final date = parse(trimmed);
    if (date == null) {
      return trimmed;
    }
    return '${_months[date.month - 1]} ${date.year}';
  }

  static DateTime? parse(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    return DateTime.tryParse(trimmed) ??
        DateTime.tryParse('$trimmed-01') ??
        _parseDisplay(trimmed);
  }

  static String range({
    required String? startDate,
    required String? endDate,
    required bool isCurrent,
  }) {
    final start = format(startDate);
    final end = isCurrent ? 'Present' : format(endDate);
    if (start == null) {
      return end ?? '';
    }
    if (end == null || start == end) {
      return start;
    }
    return '$start - $end';
  }

  static DateTime? _parseDisplay(String value) {
    final parts = value.split(' ');
    if (parts.length != 2) {
      return null;
    }
    final month = _months.indexOf(parts.first) + 1;
    final year = int.tryParse(parts.last);
    return month < 1 || year == null ? null : DateTime(year, month);
  }
}