import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/compact_date_range_picker.dart';
import '../../widgets/app_drawer.dart';

enum _Period { daily, weekly, monthly, date }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _Period _period = _Period.monthly;
  DateTimeRange? _dateRange;
  bool _loading = false;
  Map<String, dynamic>? _data;

  DateTime get _from {
    final now = DateTime.now();
    return switch (_period) {
      _Period.daily => now.subtract(const Duration(hours: 24)),
      _Period.weekly => now.subtract(const Duration(days: 7)),
      _Period.monthly => DateTime(now.year, now.month - 1, now.day),
      _Period.date => DateTime(
        _dateRange!.start.year,
        _dateRange!.start.month,
        _dateRange!.start.day,
      ),
    };
  }

  DateTime get _to {
    if (_period != _Period.date) return DateTime.now();
    return DateTime(
      _dateRange!.end.year,
      _dateRange!.end.month,
      _dateRange!.end.day + 1,
    ).subtract(const Duration(microseconds: 1));
  }

  Future<void> _selectDateRange() async {
    final today = DateTime.now();
    final selected = await showCompactDateRangePicker(
      context: context,
      title: 'Filter reports by date',
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: _dateRange,
    );
    if (selected == null || !mounted) return;

    setState(() {
      _period = _Period.date;
      _dateRange = selected;
    });
    _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await FirestoreService.instance.getReportsData(
        from: _from,
        to: _to,
      );
      if (mounted) {
        setState(() {
          _data = d;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Reports & Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined, color: Colors.white),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // Period selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: _Period.values.map((p) {
                final label = p == _Period.date
                    ? 'Date'
                    : p.name[0].toUpperCase() + p.name.substring(1);
                final active = p == _period;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (p == _Period.date) {
                        _selectDateRange();
                      } else {
                        setState(() => _period = p);
                        _load();
                      }
                    },
                    child: Tooltip(
                      message: p == _Period.date
                          ? _dateRange == null
                                ? 'Select date range'
                                : '${DateFormat('MMM d, yyyy').format(_dateRange!.start)} – '
                                      '${DateFormat('MMM d, yyyy').format(_dateRange!.end)}'
                          : label,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: active ? AppColors.purple : AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active ? AppColors.purple : AppColors.border,
                          ),
                        ),
                        child: p == _Period.date
                            ? Icon(
                                Icons.calendar_month_outlined,
                                size: 16,
                                color: active
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              )
                            : Text(
                                label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: active
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: active
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_period == _Period.date && _dateRange != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${DateFormat('MMM d, yyyy').format(_dateRange!.start)} – '
                '${DateFormat('MMM d, yyyy').format(_dateRange!.end)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _data == null
                ? const Center(
                    child: Text(
                      'No data available',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : _ReportsBody(data: _data!),
          ),
        ],
      ),
    );
  }
}

class _ReportsBody extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ReportsBody({required this.data});

  @override
  Widget build(BuildContext context) {
    final total = (data['totalOrders'] as int?) ?? 0;
    final revenue = (data['totalRevenue'] as double?) ?? 0.0;
    final completed = (data['completedOrders'] as int?) ?? 0;
    final pending = (data['pendingOrders'] as int?) ?? 0;
    final topArtworks = (data['topArtworks'] as List<dynamic>? ?? [])
        .cast<MapEntry<String, int>>();
    final topArtists = (data['topArtists'] as List<dynamic>? ?? [])
        .cast<MapEntry<String, double>>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary cards
          Row(
            children: [
              _SCard(
                'Total Orders',
                '$total',
                Icons.shopping_bag_outlined,
                AppColors.purple,
              ),
              const SizedBox(width: 10),
              _SCard(
                'Revenue',
                '₱${revenue.toStringAsFixed(0)}',
                Icons.payments_outlined,
                AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _SCard(
                'Completed',
                '$completed',
                Icons.check_circle_outline,
                AppColors.info,
              ),
              const SizedBox(width: 10),
              _SCard(
                'Pending',
                '$pending',
                Icons.pending_outlined,
                AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Orders pie chart
          if (total > 0) ...[
            _SectionCard(
              title: 'Sales vs Orders',
              child: SizedBox(
                height: 220,
                child: Row(
                  children: [
                    Expanded(
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 44,
                          sections: [
                            if (completed > 0)
                              PieChartSectionData(
                                value: completed.toDouble(),
                                color: AppColors.success,
                                title: '$completed',
                                radius: 64,
                                titleStyle: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (pending > 0)
                              PieChartSectionData(
                                value: pending.toDouble(),
                                color: AppColors.warning,
                                title: '$pending',
                                radius: 64,
                                titleStyle: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (total - completed - pending > 0)
                              PieChartSectionData(
                                value: (total - completed - pending).toDouble(),
                                color: AppColors.info,
                                title: '${total - completed - pending}',
                                radius: 64,
                                titleStyle: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Leg(AppColors.success, 'Completed'),
                        _Leg(AppColors.warning, 'Pending'),
                        _Leg(AppColors.info, 'Other'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Top Selling Artworks
          if (topArtworks.isNotEmpty) ...[
            _SectionCard(
              title: 'Top Selling Artworks',
              child: SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    barGroups: topArtworks
                        .asMap()
                        .entries
                        .map(
                          (e) => BarChartGroupData(
                            x: e.key,
                            barRods: [
                              BarChartRodData(
                                toY: e.value.value.toDouble(),
                                color: AppColors.purple,
                                width: 24,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) {
                            final idx = v.toInt();
                            if (idx >= topArtworks.length) {
                              return const SizedBox.shrink();
                            }
                            final name = topArtworks[idx].key;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                name.length > 10
                                    ? '${name.substring(0, 10)}...'
                                    : name,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    gridData: FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Top Artists
          if (topArtists.isNotEmpty) ...[
            _SectionCard(
              title: 'Top Artists by Revenue',
              child: Column(
                children: [
                  ...topArtists.asMap().entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppColors.purple.withValues(
                              alpha: 0.15,
                            ),
                            child: Text(
                              '${e.key + 1}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.purple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.value.key,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                LinearProgressIndicator(
                                  value: topArtists.isNotEmpty
                                      ? e.value.value / topArtists.first.value
                                      : 0,
                                  backgroundColor: AppColors.purpleSurface,
                                  color: AppColors.purple,
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '₱${e.value.value.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.khakiDark,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Empty state
          if (total == 0)
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  const Icon(
                    Icons.bar_chart_outlined,
                    size: 80,
                    color: AppColors.border,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No data for this period',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Try selecting a wider period',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _SCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _SCard(this.label, this.value, this.icon, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Leg extends StatelessWidget {
  final Color color;
  final String label;
  const _Leg(this.color, this.label);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
