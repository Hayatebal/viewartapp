import 'dart:async';
import 'package:flutter/material.dart';
import '../models/cart_model.dart';
import '../models/artwork_model.dart';
import '../models/art_material_model.dart';
import '../services/firestore_service.dart';

/// Shopping cart state synced with Firestore
class CartProvider extends ChangeNotifier {
  final FirestoreService _fs = FirestoreService.instance;

  List<CartItemModel> _items = [];
  StreamSubscription<List<CartItemModel>>? _sub;
  String? _userId;

  List<CartItemModel> get items => _items;
  int get itemCount => _items.fold(0, (s, i) => s + i.quantity);
  double get total => _items.fold(0.0, (s, i) => s + i.subtotal);
  bool get isEmpty => _items.isEmpty;

  void init(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _sub?.cancel();
    _sub = _fs.streamCart(userId).listen((items) {
      _items = items;
      notifyListeners();
    });
  }

  void reset() {
    _sub?.cancel();
    _sub = null;
    _userId = null;
    _items = [];
    notifyListeners();
  }

  Future<void> addArtwork(ArtworkModel a) async {
    if (a.isAuction) {
      throw StateError('Auction artworks cannot be added to the cart.');
    }
    if (a.isSold || !a.isAvailable) {
      throw StateError('This artwork has already been sold.');
    }
    if (_userId == null) return;
    await _fs.addToCart(CartItemModel(
      id: '',
      userId: _userId!,
      itemId: a.id,
      itemType: CartItemType.artwork,
      itemName: a.title,
      itemImageUrl: a.imageUrls.isNotEmpty ? a.imageUrls.first : null,
      unitPrice: a.price,
      quantity: 1,
      artistId: a.artistId,
      addedAt: DateTime.now(),
    ));
    // Firestore stream will update local cart items after the change
  }

  Future<void> addMaterial(ArtMaterialModel m, {int qty = 1}) async {
    if (_userId == null) return;
    await _fs.addToCart(CartItemModel(
      id: '',
      userId: _userId!,
      itemId: m.id,
      itemType: CartItemType.material,
      itemName: m.name,
      itemImageUrl: m.imageUrls.isNotEmpty ? m.imageUrls.first : null,
      unitPrice: m.price,
      quantity: qty,
      addedAt: DateTime.now(),
    ));
  }

  Future<void> updateQty(String cartItemId, int qty) async {
    if (_userId == null) return;
    final prevItems = [..._items];
    if (qty <= 0) {
      _items = _items.where((i) => i.id != cartItemId).toList();
    } else {
      _items = _items
          .map((i) => i.id == cartItemId ? i.copyWith(quantity: qty) : i)
          .toList();
    }
    notifyListeners();

    try {
      await _fs.updateCartQuantity(cartItemId, qty);
    } catch (e) {
      _items = prevItems;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> remove(String cartItemId) async {
    if (_userId == null) return;
    final prevItems = [..._items];
    _items = _items.where((i) => i.id != cartItemId).toList();
    notifyListeners();

    try {
      await _fs.removeFromCart(cartItemId);
    } catch (e) {
      _items = prevItems;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> clearCart() async {
    if (_userId == null) return;
    final prevItems = [..._items];
    _items = [];
    notifyListeners();

    try {
      await _fs.clearCart(_userId!);
    } catch (e) {
      _items = prevItems;
      notifyListeners();
      rethrow;
    }
  }

  bool contains(String itemId) => _items.any((i) => i.itemId == itemId);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
