import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// A null [date] means the person chose to clear the field.
class MonthYearResult {
  const MonthYearResult(this.date);

  final DateTime? date;
}

/// Picks a month and year. Months outside the allowed range are disabled.
Future<MonthYearResult?> showMonthYearPicker({
  required BuildContext context,
  required String title,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  int key(DateTime date) => date.year * 12 + date.month - 1;
  final first = key(firstDate);
  final last = key(lastDate);
  var selected = key(initialDate).clamp(first, last);
  var year = selected ~/ 12;

  return showDialog<MonthYearResult>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        backgroundColor: AppColors.surface,
        scrollable: true,
        title: Text(title),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<int>(
                key: const ValueKey('month_picker_year'),
                value: year,
                isExpanded: true,
                menuMaxHeight: 320,
                items: [
                  for (var y = lastDate.year; y >= firstDate.year; y--)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onChanged: (value) => setState(() {
                  year = value!;
                  selected = (year * 12 + selected % 12).clamp(first, last);
                }),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (var month = 0; month < 12; month++)
                    ChoiceChip(
                      key: ValueKey('month_picker_${month + 1}'),
                      label: Text(months[month]),
                      selected: selected == year * 12 + month,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: selected == year * 12 + month
                            ? AppColors.background
                            : AppColors.primaryText,
                      ),
                      onSelected:
                      year * 12 + month < first ||
                          year * 12 + month > last
                          ? null
                          : (_) => setState(() => selected = year * 12 + month),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(const MonthYearResult(null)),
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              MonthYearResult(DateTime(selected ~/ 12, selected % 12 + 1)),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}
