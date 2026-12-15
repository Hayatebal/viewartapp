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
  bool _isLoading = false;
  Object? _loadError;

  List<CartItemModel> get items => _items;
  int get itemCount => _items.fold(0, (s, i) => s + i.quantity);
  double get total => _items.fold(0.0, (s, i) => s + i.subtotal);
  bool get isEmpty => _items.isEmpty;
  bool get isLoading => _isLoading;
  Object? get loadError => _loadError;

  void init(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _items = [];
    _isLoading = true;
    _loadError = null;
    _sub?.cancel();
    notifyListeners();
    _sub = _fs.streamCart(userId).listen(
      (items) {
        _items = items;
        _isLoading = false;
        _loadError = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        _isLoading = false;
        _loadError = error;
        notifyListeners();
      },
    );
  }

  void reset() {
    _sub?.cancel();
    _sub = null;
    _userId = null;
    _items = [];
    _isLoading = false;
    _loadError = null;
    notifyListeners();
  }

  Future<void> addArtwork(ArtworkModel a) async {
    if (a.isAuction) {
      throw StateError('Auction artworks cannot be added to the cart.');
    }
    if (a.isSold || !a.isAvailable) {
      throw StateError('This artwork has already been sold.');
    }
    final userId = _userId;
    if (userId == null) {
      throw StateError('Your cart is still loading. Please try again.');
    }
    final savedItem = await _fs.addToCart(CartItemModel(
      id: '',
      userId: userId,
      itemId: a.id,
      itemType: CartItemType.artwork,
      itemName: a.title,
      itemImageUrl: a.imageUrls.isNotEmpty ? a.imageUrls.first : null,
      unitPrice: a.price,
      quantity: 1,
      artistId: a.artistId,
      addedAt: DateTime.now(),
    ));
    _upsertItem(savedItem);
  }

  Future<void> addMaterial(ArtMaterialModel m, {int qty = 1}) async {
    final userId = _userId;
    if (userId == null) {
      throw StateError('Your cart is still loading. Please try again.');
    }
    final savedItem = await _fs.addToCart(CartItemModel(
      id: '',
      userId: userId,
      itemId: m.id,
      itemType: CartItemType.material,
      itemName: m.name,
      itemImageUrl: m.imageUrls.isNotEmpty ? m.imageUrls.first : null,
      unitPrice: m.price,
      quantity: qty,
      addedAt: DateTime.now(),
    ));
    _upsertItem(savedItem);
  }

  void _upsertItem(CartItemModel item) {
    final index = _items.indexWhere((existing) => existing.id == item.id);
    if (index == -1) {
      _items = [..._items, item]
        ..sort((a, b) => a.addedAt.compareTo(b.addedAt));
    } else {
      _items = [
        for (var i = 0; i < _items.length; i++)
          if (i == index) item else _items[i],
      ];
    }
    notifyListeners();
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
