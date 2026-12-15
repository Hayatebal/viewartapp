import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

Future<DateTimeRange?> showCompactDateRangePicker({
  required BuildContext context,
  required String title,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTimeRange? initialDateRange,
}) {
  var start = initialDateRange?.start;
  var end = initialDateRange?.end;

  return showDialog<DateTimeRange>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: firstDate,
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
                  firstDate: start ?? firstDate,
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
}
