import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../utils/app_colors.dart';

class OrderSearchFilterBar extends StatelessWidget {
  final DateTimeRange? dateRange;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<DateTimeRange?> onDateRangeChanged;

  const OrderSearchFilterBar({
    super.key,
    required this.dateRange,
    required this.onSearchChanged,
    required this.onDateRangeChanged,
  });

  Future<void> _selectDateRange(BuildContext context) async {
    final today = DateTime.now();
    final lastDate = DateTime(today.year, today.month, today.day);
    var start = dateRange?.start;
    var end = dateRange?.end;

    final selectedRange = await showDialog<DateTimeRange>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Filter orders by date'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: lastDate,
                    initialDate: start ?? end ?? lastDate,
                    helpText: 'Select start date',
                  );
                  if (picked == null) return;
                  setDialogState(() {
                    start = picked;
                    if (end == null || end!.isBefore(picked)) end = picked;
                  });
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  start == null
                      ? 'Start date'
                      : 'Start: ${DateFormat.yMMMd().format(start!)}',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: start ?? DateTime(2000),
                    lastDate: lastDate,
                    initialDate: end ?? start ?? lastDate,
                    helpText: 'Select end date',
                  );
                  if (picked == null) return;
                  setDialogState(() => end = picked);
                },
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  end == null
                      ? 'End date'
                      : 'End: ${DateFormat.yMMMd().format(end!)}',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: start == null || end == null
                  ? null
                  : () => Navigator.pop(
                      dialogContext,
                      DateTimeRange(start: start!, end: end!),
                    ),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (selectedRange != null) onDateRangeChanged(selectedRange);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search by buyer or order ID...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: onSearchChanged,
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: dateRange == null
              ? 'Filter by date'
              : '${DateFormat.yMMMd().format(dateRange!.start)} – ${DateFormat.yMMMd().format(dateRange!.end)}',
          onPressed: () => _selectDateRange(context),
          style: IconButton.styleFrom(
            foregroundColor: AppColors.purple,
            backgroundColor: dateRange == null
                ? AppColors.surface
                : AppColors.purpleSurface,
          ),
          icon: const Icon(Icons.calendar_month_outlined),
        ),
        if (dateRange != null)
          IconButton(
            tooltip: 'Clear date filter',
            onPressed: () => onDateRangeChanged(null),
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }
}
