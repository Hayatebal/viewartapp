import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/notification_model.dart';
import '../../models/order_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/order_search_filter_bar.dart';

class ManageOrdersScreen extends StatefulWidget {
  const ManageOrdersScreen({super.key});
  @override
  State<ManageOrdersScreen> createState() => _ManageOrdersScreenState();
}

class _ManageOrdersScreenState extends State<ManageOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _search = '';
  DateTimeRange? _dateRange;

  static const _statuses = [
    'All',
    'Pending',
    'Processing',
    'Shipped',
    'Delivered',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _statuses.length, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Manage Orders'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.khaki,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          isScrollable: true,
          tabs: _statuses.map((s) => Tab(text: s)).toList(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: OrderSearchFilterBar(
              dateRange: _dateRange,
              onSearchChanged: (value) =>
                  setState(() => _search = value.toLowerCase()),
              onDateRangeChanged: (range) => setState(() => _dateRange = range),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OrderModel>>(
              stream: FirestoreService.instance.streamAllOrders(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var all = snap.data ?? [];
                if (_search.isNotEmpty) {
                  all = all
                      .where(
                        (o) =>
                            o.buyerName.toLowerCase().contains(_search) ||
                            o.id.toLowerCase().contains(_search),
                      )
                      .toList();
                }
                if (_dateRange != null) {
                  final start = DateTime(
                    _dateRange!.start.year,
                    _dateRange!.start.month,
                    _dateRange!.start.day,
                  );
                  final endExclusive = DateTime(
                    _dateRange!.end.year,
                    _dateRange!.end.month,
                    _dateRange!.end.day,
                  );
                  final exclusiveEnd = endExclusive.add(
                    const Duration(days: 1),
                  );
                  all = all
                      .where(
                        (order) =>
                            !order.createdAt.isBefore(start) &&
                            order.createdAt.isBefore(exclusiveEnd),
                      )
                      .toList();
                }
                return TabBarView(
                  controller: _tab,
                  children: _statuses.map((s) {
                    final filtered = s == 'All'
                        ? all
                        : all
                              .where(
                                (o) =>
                                    o.status.toLowerCase() == s.toLowerCase(),
                              )
                              .toList();
                    return _OrderList(orders: filtered);
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<OrderModel> orders;
  const _OrderList({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              size: 64,
              color: AppColors.border,
            ),
            SizedBox(height: 12),
            Text(
              'No orders found',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _OrderCard(order: orders[i]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  Color get _statusColor => switch (order.status) {
    'delivered' => AppColors.success,
    'cancelled' => AppColors.error,
    'shipped' => AppColors.info,
    'processing' => AppColors.purple,
    _ => AppColors.warning,
  };

  Future<void> _updateStatus(BuildContext context) async {
    final statuses = [
      'pending',
      'processing',
      'shipped',
      'delivered',
      'cancelled',
    ];
    String selected = order.status;
    final trackCtrl = TextEditingController(text: order.trackingNumber);
    final cancelCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Update Order Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Order #${order.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selected,
                decoration: const InputDecoration(labelText: 'New Status'),
                items: statuses
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setS(() => selected = v!),
              ),
              if (selected == 'shipped') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: trackCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tracking Number',
                    hintText: 'Enter tracking number',
                  ),
                ),
              ],
              if (selected == 'cancelled') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: cancelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cancellation Reason',
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await FirestoreService.instance.updateOrderStatus(
        order.id,
        selected,
        trackingNumber: selected == 'shipped' && trackCtrl.text.isNotEmpty
            ? trackCtrl.text.trim()
            : null,
        cancelReason: selected == 'cancelled' && cancelCtrl.text.isNotEmpty
            ? cancelCtrl.text.trim()
            : null,
      );

      final orderNumber = order.id.substring(0, 8).toUpperCase();
      final buyerMessage = selected == 'shipped'
          ? 'Your order #$orderNumber has been shipped${trackCtrl.text.isNotEmpty ? ' (Tracking: ${trackCtrl.text.trim()})' : ''}.'
          : selected == 'cancelled'
          ? 'Your order #$orderNumber has been cancelled${cancelCtrl.text.isNotEmpty ? ' — ${cancelCtrl.text.trim()}' : ''}.'
          : 'Your order #$orderNumber is now ${selected.toUpperCase()}.';

      await FirestoreService.instance.addNotification(
        NotificationModel(
          id: '',
          userId: order.buyerId,
          title: 'Order #$orderNumber updated',
          message: buyerMessage,
          type: 'orders',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );

      final artistIds = order.items
          .map((item) => item.artistId)
          .whereType<String>()
          .where((id) => id.isNotEmpty && id != order.buyerId)
          .toSet();
      if (artistIds.isNotEmpty) {
        final artistMessage = selected == 'shipped'
            ? 'Order #$orderNumber containing your artwork(s) has been marked shipped.'
            : selected == 'cancelled'
            ? 'Order #$orderNumber containing your artwork(s) has been cancelled.'
            : 'Order #$orderNumber containing your artwork(s) is now ${selected.toUpperCase()}.';
        for (final artistId in artistIds) {
          await FirestoreService.instance.addNotification(
            NotificationModel(
              id: '',
              userId: artistId,
              title: 'Order status updated',
              message: artistMessage,
              type: 'sales',
              isRead: false,
              createdAt: DateTime.now(),
            ),
          );
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order status updated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _viewDetails(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _OrderDetailSheet(order: order),
  );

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
                '#${order.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  order.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    color: _statusForeground(order.status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 14,
                color: AppColors.purple,
              ),
              const SizedBox(width: 4),
              Text(
                'Buyer: ${order.buyerName}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: AppColors.textHint,
              ),
              const SizedBox(width: 4),
              Text(
                DateFormat('MMM d, yyyy · h:mm a').format(order.createdAt),
                style: const TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ],
          ),
          const Divider(height: 14),
          ...order.items
              .take(2)
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.itemName} × ${item.quantity}',
                          style: const TextStyle(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '₱${(item.unitPrice * item.quantity).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          if (order.items.length > 2)
            Text(
              '+${order.items.length - 2} more items',
              style: const TextStyle(color: AppColors.textHint, fontSize: 12),
            ),
          const Divider(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₱${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.purple,
                  fontSize: 15,
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _viewDetails(context),
                    child: const Text('Details'),
                  ),
                  const SizedBox(width: 4),
                  if (order.status != 'delivered' &&
                      order.status != 'cancelled')
                    ElevatedButton(
                      onPressed: () => _updateStatus(context),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                      ),
                      child: const Text(
                        'Update',
                        style: TextStyle(fontSize: 12),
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

Color _statusForeground(String status) => switch (status) {
  'delivered' => const Color(0xFF1B5E20),
  'cancelled' => const Color(0xFFB71C1C),
  'shipped' => const Color(0xFF0D47A1),
  'processing' => AppColors.purpleDark,
  _ => const Color(0xFF7A4F00),
};

class _OrderDetailSheet extends StatelessWidget {
  final OrderModel order;
  const _OrderDetailSheet({required this.order});

  Color get _statusColor => switch (order.status) {
    'delivered' => AppColors.success,
    'cancelled' => AppColors.error,
    'shipped' => AppColors.info,
    'processing' => AppColors.purple,
    _ => AppColors.warning,
  };

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    expand: false,
    builder: (_, ctrl) => Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        controller: ctrl,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${order.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status.toUpperCase(),
                  style: TextStyle(
                    color: _statusForeground(order.status),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Label('Buyer Information'),
          _Row('Name', order.buyerName),
          _Row('Date', DateFormat('MMMM d, yyyy').format(order.createdAt)),
          _Row('Payment', order.paymentMethod),
          const SizedBox(height: 12),
          _Label('Shipping Address'),
          _Row('Street', order.shippingAddress.line1),
          _Row('City', order.shippingAddress.city),
          _Row('ZIP', order.shippingAddress.postalCode),
          if (order.trackingNumber != null)
            _Row('Tracking #', order.trackingNumber!),
          if (order.cancelReason != null)
            _Row('Cancel Reason', order.cancelReason!),
          const SizedBox(height: 12),
          _Label('Order Items'),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.itemName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Qty: ${item.quantity} · ₱${item.unitPrice.toStringAsFixed(2)} each',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₱${(item.unitPrice * item.quantity).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.purple,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'TOTAL  ₱${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.purple,
        fontSize: 13,
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  final String l, v;
  const _Row(this.l, this.v);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(
            l,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
