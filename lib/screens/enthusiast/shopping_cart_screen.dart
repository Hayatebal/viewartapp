import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../models/cart_model.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';

class ShoppingCartScreen extends StatefulWidget {
  const ShoppingCartScreen({super.key});
  @override
  State<ShoppingCartScreen> createState() => _ShoppingCartScreenState();
}

class _ShoppingCartScreenState extends State<ShoppingCartScreen> {
  bool _checkingOut = false;
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _zipCtrl = TextEditingController();
  String _payMethod = 'Cash on Delivery';

  @override
  void dispose() {
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _zipCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkout(List<CartItemModel> items) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Checkout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Delivery Address:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _addressCtrl,
              decoration: const InputDecoration(labelText: 'Street Address *'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(labelText: 'City *'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _zipCtrl,
                    decoration: const InputDecoration(labelText: 'ZIP Code'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _payMethod,
              decoration: const InputDecoration(labelText: 'Payment Method'),
              items: [
                'Cash on Delivery',
                'GCash',
                'Bank Transfer',
              ].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) => setState(() => _payMethod = v!),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_addressCtrl.text.isEmpty || _cityCtrl.text.isEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Enter address')));
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Confirm Order'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _checkingOut = true);
    final user = context.read<AuthProvider>().userModel!;
    final cart = context.read<CartProvider>();
    try {
      final subtotal = items.fold<double>(0, (s, c) => s + c.subtotal);
      final shippingFee = double.parse(
        (subtotal * AppConstants.shippingFeeRate).toStringAsFixed(2),
      );
      final platformFee = double.parse(
        (subtotal * AppConstants.platformFeeRate).toStringAsFixed(2),
      );
      final order = OrderModel(
        id: '',
        buyerId: user.uid,
        buyerName: user.fullName,
        buyerEmail: user.email,
        items: items
            .map(
              (c) => OrderItemModel(
                itemId: c.itemId,
                itemName: c.itemName,
                itemType: c.itemType.name,
                unitPrice: c.unitPrice,
                quantity: c.quantity,
                itemImageUrl: c.itemImageUrl,
                artistId: c.artistId,
              ),
            )
            .toList(),
        shippingAddress: AddressModel(
          fullName: user.fullName,
          line1: _addressCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          province: '',
          postalCode: _zipCtrl.text.trim(),
          phone: '',
        ),
        paymentMethod: _payMethod,
        status: 'pending',
        subtotal: subtotal,
        platformFee: platformFee,
        shippingFee: shippingFee,
        total: subtotal + shippingFee + platformFee,
        createdAt: DateTime.now(),
      );
      await FirestoreService.instance.placeOrder(order);
      await cart.clearCart();
      _addressCtrl.clear();
      _cityCtrl.clear();
      _zipCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order placed successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pushNamed(context, '/purchases');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = cart.items;
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: Text('Cart (${cart.itemCount})'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Clear Cart'),
                    content: const Text('Remove all items?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('No'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (ok == true) cart.clearCart();
              },
              child: const Text(
                'Clear',
                style: TextStyle(color: Colors.white70),
              ),
            ),
        ],
      ),
      body: cart.isLoading && items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cart.loadError != null && items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load your cart.\n${cart.loadError}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            )
          : items.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 80,
                    color: AppColors.border,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Your cart is empty',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Browse artworks or materials to add items',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _CartTile(
                      item: items[i],
                      onRemove: () => cart.remove(items[i].id),
                      onQtyChange: (q) => cart.updateQty(items[i].id, q),
                    ),
                  ),
                ),
                _OrderSummary(
                  items: items,
                  onCheckout: () => _checkout(items),
                  busy: _checkingOut,
                ),
              ],
            ),
    );
  }
}

class _CartTile extends StatelessWidget {
  final CartItemModel item;
  final VoidCallback onRemove;
  final void Function(int) onQtyChange;
  const _CartTile({
    required this.item,
    required this.onRemove,
    required this.onQtyChange,
  });

  @override
  Widget build(BuildContext context) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    elevation: 1,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: item.itemImageUrl ?? '',
              width: 72,
              height: 72,
              fit: BoxFit.fill,
              errorWidget: (_, _, _) => Container(
                width: 72,
                height: 72,
                color: AppColors.surface,
                child: const Icon(
                  Icons.image_outlined,
                  color: AppColors.border,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.itemName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '₱${item.unitPrice.toStringAsFixed(2)} each',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₱${item.subtotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.purple,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                  size: 20,
                ),
                onPressed: onRemove,
              ),
              Row(
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: ElevatedButton(
                      onPressed: item.quantity > 1
                          ? () => onQtyChange(item.quantity - 1)
                          : null,
                      style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Icon(Icons.remove, size: 14),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: ElevatedButton(
                      onPressed: () => onQtyChange(item.quantity + 1),
                      style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Icon(Icons.add, size: 14),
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

class _OrderSummary extends StatelessWidget {
  final List<CartItemModel> items;
  final VoidCallback onCheckout;
  final bool busy;
  const _OrderSummary({
    required this.items,
    required this.onCheckout,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) {
    final subtotal = items.fold<double>(0, (s, i) => s + i.subtotal);
    final shipping = double.parse(
      (subtotal * AppConstants.shippingFeeRate).toStringAsFixed(2),
    );
    final platformFee = double.parse(
      (subtotal * AppConstants.platformFeeRate).toStringAsFixed(2),
    );
    final total = subtotal + shipping + platformFee;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Row('Subtotal', '₱${subtotal.toStringAsFixed(2)}'),
            _Row('Shipping', '₱${shipping.toStringAsFixed(2)}'),
            _Row('Platform Fee', '₱${platformFee.toStringAsFixed(2)}'),
            const Divider(),
            _Row('Total', '₱${total.toStringAsFixed(2)}', bold: true),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: busy ? null : onCheckout,
                child: busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Proceed to Checkout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String l, v;
  final bool bold;
  const _Row(this.l, this.v, {this.bold = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l, style: TextStyle(color: bold ? null : AppColors.textSecondary)),
        Text(
          v,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            fontSize: bold ? 16 : 14,
            color: bold ? AppColors.purple : null,
          ),
        ),
      ],
    ),
  );
}
