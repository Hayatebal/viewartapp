import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class MySalesScreen extends StatelessWidget {
  const MySalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().userModel!.uid;
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('My Sales'),
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: FirestoreService.instance.streamArtistTransactions(uid),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return Center(
              child: Text(
                'Failed to load sales: ${snap.error}',
                style: const TextStyle(color: AppColors.error),
              ),
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final txs = snap.data ?? [];
          final total = txs.fold<double>(0, (s, t) => s + t.netAmount);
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
                      Icons.trending_up,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Earnings',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Text(
                          '₱${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${txs.length} sales',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: txs.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.trending_up_outlined,
                              size: 80,
                              color: AppColors.border,
                            ),
                            SizedBox(height: 16),
                            Text(
                              "No sales yet",
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              "Your earnings will appear here once artworks are sold",
                              style: TextStyle(
                                color: AppColors.textHint,
                                fontSize: 13,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: txs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final t = txs[i];
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 1,
                            child: ListTile(
                              onTap: () => _showSaleDetails(context, t),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.khakiSurface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.sell_outlined,
                                  color: AppColors.khakiDark,
                                  size: 22,
                                ),
                              ),
                              title: Text(
                                t.itemName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Buyer: ${t.buyerName}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    DateFormat(
                                      'MMM d, yyyy',
                                    ).format(t.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ],
                              ),
                              isThreeLine: true,
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '₱${t.netAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.khakiDark,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '(net)',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _showSaleDetails(
  BuildContext context,
  TransactionModel sale,
) async {
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(sale.itemName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Buyer: ${sale.buyerName}'),
          const SizedBox(height: 8),
          Text('Order ID: ${sale.orderId}'),
          Text('Payment: ${sale.paymentMethod}'),
          Text('Date: ${DateFormat('MMM d, yyyy').format(sale.createdAt)}'),
          const Divider(height: 24),
          Text('Sale amount: ₱${sale.amount.toStringAsFixed(2)}'),
          Text('Platform fee: ₱${sale.platformFee.toStringAsFixed(2)}'),
          Text('Net to you: ₱${sale.netAmount.toStringAsFixed(2)}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
