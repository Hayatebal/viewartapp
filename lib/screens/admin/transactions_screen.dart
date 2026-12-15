import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/transaction_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/compact_date_range_picker.dart';
import '../../widgets/app_drawer.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _search = '';
  DateTimeRange? _dateRange;

  Future<void> _selectDateRange() async {
    final today = DateTime.now();
    final selected = await showCompactDateRangePicker(
      context: context,
      title: 'Filter transactions by date',
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: _dateRange,
    );
    if (selected != null && mounted) {
      setState(() => _dateRange = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Transactions'),
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: FirestoreService.instance.streamAllTransactions(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          var txs = snap.data ?? [];
          if (_search.isNotEmpty) {
            txs = txs
                .where(
                  (t) =>
                      t.buyerName.toLowerCase().contains(_search) ||
                      t.id.toLowerCase().contains(_search) ||
                      t.itemName.toLowerCase().contains(_search) ||
                      (t.artistName?.toLowerCase().contains(_search) ?? false),
                )
                .toList();
          }
          if (_dateRange != null) {
            final start = DateTime(
              _dateRange!.start.year,
              _dateRange!.start.month,
              _dateRange!.start.day,
            );
            final exclusiveEnd = DateTime(
              _dateRange!.end.year,
              _dateRange!.end.month,
              _dateRange!.end.day,
            ).add(const Duration(days: 1));
            txs = txs
                .where(
                  (transaction) =>
                      !transaction.createdAt.isBefore(start) &&
                      transaction.createdAt.isBefore(exclusiveEnd),
                )
                .toList();
          }
          final totalRevenue = txs.fold<double>(0, (s, t) => s + t.platformFee);

          return Column(
            children: [
              // Revenue banner
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.khakiDark, AppColors.khaki],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.payments_outlined,
                      color: Colors.white,
                      size: 36,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'App Revenue',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '₱${totalRevenue.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${txs.length} transaction${txs.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search by buyer, item, ID...',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (v) =>
                            setState(() => _search = v.toLowerCase()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: _dateRange == null
                          ? 'Filter by date'
                          : 'Change date range: '
                                '${DateFormat('MMM d, yyyy').format(_dateRange!.start)} – '
                                '${DateFormat('MMM d, yyyy').format(_dateRange!.end)}',
                      child: SizedBox(
                        width: 52,
                        height: 56,
                        child: OutlinedButton(
                          onPressed: _selectDateRange,
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          child: Icon(
                            Icons.calendar_month_outlined,
                            color: _dateRange == null
                                ? AppColors.textSecondary
                                : AppColors.purple,
                          ),
                        ),
                      ),
                    ),
                    if (_dateRange != null)
                      IconButton(
                        tooltip: 'Clear date filter',
                        onPressed: () => setState(() => _dateRange = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: txs.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 64,
                              color: AppColors.border,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No transactions found',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: txs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _TxCard(tx: txs[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TxCard extends StatelessWidget {
  final TransactionModel tx;
  const _TxCard({required this.tx});

  Color get _statusColor => switch (tx.status) {
    'completed' => AppColors.success,
    'refunded' => AppColors.error,
    'pending' => AppColors.warning,
    _ => AppColors.info,
  };

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TXN-${tx.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: AppColors.purple,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  tx.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    color: _statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tx.itemName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 13,
                color: AppColors.textHint,
              ),
              const SizedBox(width: 3),
              Text(
                'Buyer: ${tx.buyerName}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (tx.artistName != null)
            Row(
              children: [
                const Icon(
                  Icons.brush_outlined,
                  size: 13,
                  color: AppColors.textHint,
                ),
                const SizedBox(width: 3),
                Text(
                  'Seller: ${tx.artistName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.payment_outlined,
                size: 13,
                color: AppColors.textHint,
              ),
              const SizedBox(width: 3),
              Text(
                tx.paymentMethod,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: AppColors.textHint,
              ),
              const SizedBox(width: 3),
              Text(
                DateFormat('MMM d, yyyy').format(tx.createdAt),
                style: const TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ],
          ),
          const Divider(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Platform Fee',
                    style: TextStyle(fontSize: 11, color: AppColors.textHint),
                  ),
                  Text(
                    '-PHP ${tx.platformFee.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Net to Seller',
                    style: TextStyle(fontSize: 11, color: AppColors.textHint),
                  ),
                  Text(
                    'PHP ${tx.netAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Amount',
                    style: TextStyle(fontSize: 11, color: AppColors.textHint),
                  ),
                  Text(
                    'PHP ${tx.amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.khakiDark,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
