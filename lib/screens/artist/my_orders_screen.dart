import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class ArtistOrdersScreen extends StatelessWidget {
  const ArtistOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Orders')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      drawer: const ArtistDrawer(currentRoute: '/artist/orders'),
      body: StreamBuilder<List<OrderModel>>(
        stream: FirestoreService.instance.streamArtistOrders(user.uid),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text('Failed to load orders: ${snap.error}', style: const TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
            ));
          }
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final orders = snap.data ?? [];
          if (orders.isEmpty) {
            return const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.shopping_bag_outlined, size: 80, color: AppColors.border),
              SizedBox(height: 16),
              Text('No orders yet', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
            ]));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _OrderCard(order: orders[i]),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  Color get _sc {
    switch (order.status) {
      case 'delivered': return AppColors.success;
      case 'cancelled': return AppColors.error;
      case 'shipped': return AppColors.info;
      case 'processing': return AppColors.purple;
      default: return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    elevation: 1,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('#${order.id.substring(0, 8).toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: _sc  .withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: _sc  .withOpacity(0.4))), child: Text(order.status.toUpperCase(), style: TextStyle(fontSize: 10, color: _sc, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 6),
        Text('Buyer: ${order.buyerName}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(DateFormat('MMM d, yyyy').format(order.createdAt), style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
        const Divider(height: 14),
        ...order.items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(item.itemName, style: const TextStyle(fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text('₱${item.unitPrice.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.purple)),
          ]),
        )),
        const Divider(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('Total: ', style: const TextStyle(color: AppColors.textSecondary)),
          Text('₱${order.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.purple, fontSize: 16)),
        ]),
      ]),
    ),
  );
}




