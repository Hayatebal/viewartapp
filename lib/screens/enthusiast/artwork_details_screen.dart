import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../../models/artwork_model.dart';
import '../../models/bid_model.dart';
import '../../models/notification_model.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';

class ArtworkDetailsScreen extends StatefulWidget {
  final ArtworkModel artwork;
  const ArtworkDetailsScreen({super.key, required this.artwork});
  @override
  State<ArtworkDetailsScreen> createState() => _ArtworkDetailsScreenState();
}

class _ArtworkDetailsScreenState extends State<ArtworkDetailsScreen> {
  int _imgIndex = 0;
  bool _busy = false;
  Timer? _auctionEndTimer;
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _zipCtrl = TextEditingController();
  String _payMethod = 'Cash on Delivery';

  @override
  void dispose() {
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _zipCtrl.dispose();
    _auctionEndTimer?.cancel();
    super.dispose();
  }

  Future<void> _addToCart(ArtworkModel artwork) async {
    final user = context.read<AuthProvider>().userModel;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await context.read<CartProvider>().addArtwork(artwork);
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

  @override
  void initState() {
    super.initState();
    final auctionEndAt = widget.artwork.auctionEndAt;
    if (auctionEndAt != null && auctionEndAt.isAfter(DateTime.now())) {
      _auctionEndTimer = Timer(auctionEndAt.difference(DateTime.now()), () {
        if (mounted) setState(() {});
      });
    }
    FirestoreService.instance.incrementViewCount(widget.artwork.id);
  }

  Future<void> _toggleFavorite() async {
    final user = context.read<AuthProvider>().userModel;
    if (user == null) return;
    await context.read<FavoritesProvider>().toggleFavorite(
      widget.artwork.id,
      artworkTitle: widget.artwork.title,
    );
    if (mounted) {
      final isFav = context
          .read<FavoritesProvider>()
          .favoriteArtworkIds
          .contains(widget.artwork.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFav ? 'Added to favorites' : 'Removed from favorites',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _buyNow(
    ArtworkModel artwork, {
    bool auctionWinner = false,
  }) async {
    final user = context.read<AuthProvider>().userModel;
    if (user == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(auctionWinner ? 'Auction Checkout' : 'Buy Now'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              auctionWinner
                  ? 'Complete your winning bid for "${artwork.title}" at ₱${artwork.currentBid.toStringAsFixed(2)}.'
                  : 'Checkout ${artwork.title}',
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
      final subtotal = auctionWinner ? artwork.currentBid : artwork.price;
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
            itemId: artwork.id,
            itemName: artwork.title,
            itemType: 'artwork',
            unitPrice: subtotal,
            quantity: 1,
            itemImageUrl: artwork.imageUrls.isNotEmpty
                ? artwork.imageUrls.first
                : null,
            artistId: artwork.artistId,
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
        notes: auctionWinner ? 'Auction winner checkout' : null,
        createdAt: DateTime.now(),
      );
      if (auctionWinner) {
        await FirestoreService.instance.placeAuctionOrder(order, artwork.id);
      } else {
        await FirestoreService.instance.placeOrder(order);
      }
      await FirestoreService.instance.addNotification(
        NotificationModel(
          id: '',
          userId: user.uid,
          title: 'Order placed',
          message: 'Your order for "${artwork.title}" is placed successfully.',
          type: 'orders',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );
      if (artwork.artistId.isNotEmpty) {
        await FirestoreService.instance.addNotification(
          NotificationModel(
            id: '',
            userId: artwork.artistId,
            title: 'Artwork ordered',
            message:
                'Your artwork "${artwork.title}" was ordered by ${user.fullName}.',
            type: 'sales',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      }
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

  Future<void> _placeBid(ArtworkModel artwork) async {
    final user = context.read<AuthProvider>().userModel;
    if (user == null) return;
    final minBid =
        (artwork.currentBid > 0 ? artwork.currentBid : artwork.price) + 1;
    final ctrl = TextEditingController(text: minBid.toStringAsFixed(0));
    final bidOk = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Bid on "${artwork.title}"'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Minimum bid: ₱${minBid.toStringAsFixed(2)}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Your bid amount (₱)',
                prefixText: '₱',
              ),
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
              final value =
                  double.tryParse(ctrl.text.replaceAll(',', '').trim()) ?? 0;
              if (value < minBid) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Bid must be at least ₱${minBid.toStringAsFixed(2)}',
                    ),
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Place Bid'),
          ),
        ],
      ),
    );
    if (bidOk != true) return;

    final value = double.tryParse(ctrl.text.replaceAll(',', '').trim()) ?? 0;
    if (value <= 0) return;

    setState(() => _busy = true);
    try {
      final bid = BidModel(
        id: '',
        artworkId: artwork.id,
        artworkTitle: artwork.title,
        bidderId: user.uid,
        bidderName: user.fullName,
        amount: value,
        createdAt: DateTime.now(),
      );
      await FirestoreService.instance.placeBid(bid);
      await FirestoreService.instance.addNotification(
        NotificationModel(
          id: '',
          userId: user.uid,
          title: 'Bid placed',
          message:
              'You placed a bid of ₱${value.toStringAsFixed(2)} on "${artwork.title}".',
          type: 'bids',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );
      if (artwork.artistId.isNotEmpty) {
        await FirestoreService.instance.addNotification(
          NotificationModel(
            id: '',
            userId: artwork.artistId,
            title: 'New auction bid',
            message:
                '${user.fullName} placed a ₱${value.toStringAsFixed(2)} bid on your artwork "${artwork.title}".',
            type: 'bids',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bid placed successfully!'),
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

  @override
  Widget build(BuildContext context) => StreamBuilder<ArtworkModel?>(
    stream: FirestoreService.instance.streamArtwork(widget.artwork.id),
    initialData: widget.artwork,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
            leading: const BackToLandingLeading(),
            title: const Text('Artwork'),
          ),
          body: Center(child: Text('Could not load artwork: ${snapshot.error}')),
        );
      }

      final a = snapshot.data ?? widget.artwork;
      final isInCart = context.watch<CartProvider>().contains(a.id);
      final isFavorited = context
          .watch<FavoritesProvider>()
          .favoriteArtworkIds
          .contains(a.id);
      final currentBid = a.currentBid;
      final auctionEnds = a.auctionEndAt;
      final auctionActive =
          a.isAuction &&
          auctionEnds != null &&
          auctionEnds.isAfter(DateTime.now());
      final auctionEnded = a.isAuction && auctionEnds != null && !auctionActive;
      final currentUserId = context.watch<AuthProvider>().userModel?.uid;
      final isAuctionWinner =
          auctionEnded && currentUserId == a.highestBidderId;
      return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            leading: const BackToLandingLeading(),
            expandedHeight: 400,
            pinned: true,
            backgroundColor: AppColors.drawerBg,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                children: [
                  PageView.builder(
                    itemCount: a.imageUrls.length,
                    onPageChanged: (i) => setState(() => _imgIndex = i),
                    itemBuilder: (_, i) => CachedNetworkImage(
                      imageUrl: a.imageUrls[i],
                      fit: BoxFit.fill,
                      placeholder: (_, _) =>
                          Container(color: AppColors.shimmerBase),
                      errorWidget: (_, _, _) => Container(
                        color: AppColors.surface,
                        child: const Icon(
                          Icons.broken_image,
                          color: AppColors.border,
                        ),
                      ),
                    ),
                  ),
                  if (a.imageUrls.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          a.imageUrls.length,
                          (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _imgIndex == i ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _imgIndex == i
                                  ? AppColors.khaki
                                  : Colors.white60,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (a.isSold)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black45,
                        child: const Center(
                          child: Text(
                            'SOLD',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 8,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          a.title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: _toggleFavorite,
                            icon: Icon(
                              isFavorited
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isFavorited
                                  ? Colors.redAccent
                                  : AppColors.khaki,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₱${a.price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.khakiDark,
                                ),
                              ),
                              if (a.isAuction)
                                Text(
                                  'Auction',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.warning,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 16,
                        color: AppColors.purple,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        a.artistName,
                        style: const TextStyle(
                          color: AppColors.purple,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.purpleSurface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          a.category,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.purple,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.brush_outlined,
                        size: 14,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        a.medium,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (a.dimensions != null) ...[
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.straighten,
                          size: 14,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          a.dimensions!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (a.yearCreated != null) ...[
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${a.yearCreated}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const Divider(height: 28),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    a.description,
                    style: const TextStyle(
                      height: 1.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (a.isAuction) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.gavel_outlined,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Current bid: ₱${currentBid.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (auctionEnds != null)
                          Text(
                            auctionActive
                                ? 'Ends ${auctionEnds.difference(DateTime.now()).inHours}h left'
                                : 'Auction ended',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(
                        Icons.visibility_outlined,
                        size: 14,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${a.viewCount} views',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
        bottomNavigationBar: a.isAvailable &&
                !a.isSold &&
                (!a.isAuction || auctionActive || isAuctionWinner)
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      if (!a.isAuction || auctionActive)
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _busy
                                ? null
                                : a.isAuction
                                ? () => _placeBid(a)
                                : () => _addToCart(a),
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
                                    a.isAuction
                                        ? Icons.gavel_outlined
                                        : (isInCart
                                              ? Icons.check_circle_outline
                                              : Icons.add_shopping_cart_outlined),
                                  ),
                            label: Text(
                              a.isAuction
                                  ? 'Place Bid'
                                  : (isInCart ? 'In Cart' : 'Add to Cart'),
                            ),
                          ),
                        ),
                      if (!a.isAuction) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.khaki,
                              foregroundColor: Colors.black,
                            ),
                            onPressed: _busy ? null : () => _buyNow(a),
                            child: const Text('Buy Now'),
                          ),
                        ),
                      ],
                      if (isAuctionWinner)
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.khaki,
                              foregroundColor: Colors.black,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _buyNow(a, auctionWinner: true),
                            child: const Text('Checkout Winning Bid'),
                          ),
                        ),
                    ],
                  ),
                ),
              )
            : null,
      );
    },
  );
}
