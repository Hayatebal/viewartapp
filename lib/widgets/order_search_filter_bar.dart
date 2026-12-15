import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../utils/app_colors.dart';
import '../utils/compact_date_range_picker.dart';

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
    final selectedRange = await showCompactDateRangePicker(
      context: context,
      title: 'Filter orders by date',
      firstDate: DateTime(2000),
      lastDate: lastDate,
      initialDateRange: dateRange,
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
