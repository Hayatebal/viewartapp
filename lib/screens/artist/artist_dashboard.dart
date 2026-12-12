import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/artwork_model.dart';
import '../../models/order_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/cart_icon_button.dart';

class ArtistDashboard extends StatelessWidget {
  const ArtistDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackToLandingLeading(),
          title: const Text('Artist Dashboard'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const DrawerLeading(),
        title: const Text('Artist Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border_outlined),
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
          ),
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      drawer: const ArtistDrawer(currentRoute: '/artist/dashboard'),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _WelcomeBanner(name: user.fullName),
            const SizedBox(height: 24),
            StreamBuilder<List<ArtworkModel>>(
              stream: FirestoreService.instance.streamArtistArtworks(user.uid),
              builder: (ctx, artSnap) {
                final artworks = artSnap.data ?? [];
                final artLoading =
                    artSnap.connectionState == ConnectionState.waiting;
                return StreamBuilder<List<OrderModel>>(
                  stream: FirestoreService.instance.streamArtistOrders(
                    user.uid,
                  ),
                  builder: (ctx, orderSnap) {
                    final orders = orderSnap.data ?? [];
                    final orderLoading =
                        orderSnap.connectionState == ConnectionState.waiting;
                    final completedOrders = orders
                        .where((o) => o.status == 'delivered')
                        .length;
                    final pendingOrders = orders
                        .where((o) => o.status == 'pending')
                        .length;
                    return StreamBuilder<List<TransactionModel>>(
                      stream: FirestoreService.instance
                          .streamArtistTransactions(user.uid),
                      builder: (ctx, txSnap) {
                        final transactions = txSnap.data ?? [];
                        final txLoading =
                            txSnap.connectionState == ConnectionState.waiting;
                        final totalRevenue = transactions.fold<double>(
                          0,
                          (sum, tx) => sum + tx.netAmount,
                        );
                        final activeArtworks = artworks
                            .where((a) => !a.isSold)
                            .length;

                        if (artLoading || orderLoading || txLoading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(context, 'Overview'),
                            const SizedBox(height: 12),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.5,
                              children: [
                                _StatCard(
                                  'Active Listings',
                                  '$activeArtworks',
                                  Icons.brush_outlined,
                                  AppColors.purple,
                                  route: '/artist/artworks',
                                ),
                                _StatCard(
                                  'Total Orders',
                                  '${orders.length}',
                                  Icons.shopping_bag_outlined,
                                  AppColors.khakiDark,
                                  route: '/artist/orders',
                                ),
                                _StatCard(
                                  'Completed',
                                  '$completedOrders',
                                  Icons.check_circle_outline,
                                  AppColors.success,
                                  route: '/artist/orders',
                                ),
                                _StatCard(
                                  'Pending',
                                  '$pendingOrders',
                                  Icons.pending_outlined,
                                  AppColors.warning,
                                  route: '/artist/orders',
                                ),
                                _StatCard(
                                  'Sales',
                                  '₱${totalRevenue.toStringAsFixed(2)}',
                                  Icons.payments_outlined,
                                  AppColors.info,
                                  route: '/artist/sales',
                                ),
                                _StatCard(
                                  'Transactions',
                                  '${transactions.length}',
                                  Icons.receipt_long_outlined,
                                  AppColors.purpleLight,
                                  route: '/artist/sales',
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _sectionTitle(context, 'Quick Access'),
                            const SizedBox(height: 12),
                            _QuickNavGrid(),
                            const SizedBox(height: 24),
                            _sectionTitle(context, 'Recent Orders'),
                            const SizedBox(height: 12),
                            if (orders.isEmpty)
                              const Center(
                                child: Text(
                                  'No orders yet',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            else
                              Column(
                                children: orders
                                    .take(3)
                                    .map(
                                      (order) =>
                                          _OrderSummaryCard(order: order),
                                    )
                                    .toList(),
                              ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
  );
}

class _WelcomeBanner extends StatelessWidget {
  final String name;
  const _WelcomeBanner({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.purpleDark, AppColors.purple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome back,',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your art business dashboard',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          ClipOval(
            child: Image.asset(
              'assets/logo.png',
              width: 44,
              height: 44,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? route;
  const _StatCard(this.label, this.value, this.icon, this.color, {this.route});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: route == null
            ? null
            : () => Navigator.pushNamed(context, route!),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickNavGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      ('My Artworks', Icons.collections_outlined, '/artist/artworks'),
      (
        'Add Artwork',
        Icons.add_photo_alternate_outlined,
        '/artist/add-artwork',
      ),
      ('My Orders', Icons.receipt_long_outlined, '/artist/orders'),
      ('My Sales', Icons.trending_up_outlined, '/artist/sales'),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 2.2,
      children: items.map((item) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, item.$3),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(item.$2, color: AppColors.purple),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.$1,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  final OrderModel order;
  const _OrderSummaryCard({required this.order});

  Color get _statusColor {
    switch (order.status) {
      case 'delivered':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      case 'shipped':
        return AppColors.info;
      case 'processing':
        return AppColors.purple;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.id.substring(0, 8).toUpperCase()}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  order.status.toUpperCase(),
                  style: TextStyle(
                    color: _statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Buyer: ${order.buyerName}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('MMM d, yyyy').format(order.createdAt),
              style: const TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
            const SizedBox(height: 8),
            Text(
              'Total: PHP ${order.total.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
