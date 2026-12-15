import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/art_material_model.dart';
import '../../models/cart_model.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/cart_icon_button.dart';

class ArtMaterialDetailsScreen extends StatefulWidget {
  final ArtMaterialModel material;
  const ArtMaterialDetailsScreen({super.key, required this.material});

  @override
  State<ArtMaterialDetailsScreen> createState() =>
      _ArtMaterialDetailsScreenState();
}

class _ArtMaterialDetailsScreenState extends State<ArtMaterialDetailsScreen> {
  bool _busy = false;
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _zipCtrl = TextEditingController();
  String _payMethod = 'Cash on Delivery';

  @override
  void dispose() {
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _zipCtrl.dispose();
    super.dispose();
  }

  Future<void> _addToCart() async {
    final user = context.read<AuthProvider>().userModel;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await context.read<CartProvider>().addMaterial(widget.material);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added to cart!'),
            backgroundColor: AppColors.success,
          ),
        );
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _buyNow() async {
    final user = context.read<AuthProvider>().userModel;
    if (user == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Buy Now'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.material.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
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
              items: const [
                DropdownMenuItem(
                  value: 'Cash on Delivery',
                  child: Text('Cash on Delivery'),
                ),
                DropdownMenuItem(value: 'GCash', child: Text('GCash')),
                DropdownMenuItem(
                  value: 'Bank Transfer',
                  child: Text('Bank Transfer'),
                ),
              ],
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
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    setState(() => _busy = true);
    try {
      final material = widget.material;
      final subtotal = material.price;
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
        items: [
          OrderItemModel(
            itemId: material.id,
            itemName: material.name,
            itemType: 'material',
            unitPrice: material.price,
            quantity: 1,
            itemImageUrl: material.imageUrls.isNotEmpty
                ? material.imageUrls.first
                : null,
          ),
        ],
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
        total: subtotal + platformFee + shippingFee,
        createdAt: DateTime.now(),
      );
      await FirestoreService.instance.placeOrder(order);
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
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final material = widget.material;
    final inCart = context.watch<CartProvider>().items.any(
      (item) =>
          item.itemId == material.id && item.itemType == CartItemType.material,
    );
    final available = material.stockQuantity > 0 && material.isAvailable;

    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: Text(material.name),
        actions: [
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (material.imageUrls.isNotEmpty)
              SizedBox(
                height: 320,
                width: double.infinity,
                child: Image.network(
                  material.imageUrls.first,
                  fit: BoxFit.fill,
                ),
              )
            else
              Container(
                height: 320,
                color: AppColors.surface,
                child: const Center(
                  child: Icon(
                    Icons.image_outlined,
                    size: 60,
                    color: AppColors.border,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    material.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    material.brand,
                    style: const TextStyle(
                      color: AppColors.purple,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _Tag(label: material.category),
                      if (material.sku != null && material.sku!.isNotEmpty)
                        _Tag(label: 'SKU: ${material.sku}'),
                      _Tag(
                        label: available
                            ? 'In stock: ${material.stockQuantity}'
                            : 'Out of stock',
                        color: available ? AppColors.success : AppColors.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '₱${material.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.khakiDark,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Description',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    material.description,
                    style: const TextStyle(
                      height: 1.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: available
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _busy ? null : _addToCart,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                inCart
                                    ? Icons.check_circle_outline
                                    : Icons.add_shopping_cart_outlined,
                              ),
                        label: Text(inCart ? 'In Cart' : 'Add to Cart'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.khaki,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: _busy ? null : _buyNow,
                        child: const Text('Buy Now'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag({required this.label, this.color = AppColors.khakiDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
