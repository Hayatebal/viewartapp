import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/artwork_model.dart';
import '../models/art_material_model.dart';
import '../models/bid_model.dart';
import '../models/cart_model.dart';
import '../models/notification_model.dart';
import '../models/order_model.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

/// Central Firestore CRUD service — singleton
class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── collection refs ───────────────────────────────────────────────────────
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);
  CollectionReference<Map<String, dynamic>> get _artworks =>
      _db.collection(AppConstants.artworksCollection);
  CollectionReference<Map<String, dynamic>> get _materials =>
      _db.collection(AppConstants.artMaterialsCollection);
  CollectionReference<Map<String, dynamic>> get _cart =>
      _db.collection(AppConstants.cartCollection);
  CollectionReference<Map<String, dynamic>> get _favorites =>
      _db.collection(AppConstants.favoritesCollection);
  CollectionReference<Map<String, dynamic>> get _bids =>
      _db.collection(AppConstants.bidsCollection);
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection(AppConstants.notificationsCollection);
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection(AppConstants.ordersCollection);
  CollectionReference<Map<String, dynamic>> get _transactions =>
      _db.collection(AppConstants.transactionsCollection);

  // ═══════════════════════════════════════════════════════════════════════════
  // USERS
  // ═══════════════════════════════════════════════════════════════════════════
  Stream<List<UserModel>> streamAllUsers() => _users
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(UserModel.fromFirestore).toList());

  Stream<UserModel?> streamUser(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? UserModel.fromFirestore(d) : null);

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? UserModel.fromFirestore(doc) : null;
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) =>
      _users.doc(uid).update({...data, 'updatedAt': Timestamp.now()});

  Future<void> toggleUserActive(String uid, bool isActive) =>
      _users.doc(uid).update({'isActive': isActive, 'updatedAt': Timestamp.now()});

  Future<void> deleteUser(String uid) => _users.doc(uid).delete();

  // ═══════════════════════════════════════════════════════════════════════════
  // ARTWORKS
  // ═══════════════════════════════════════════════════════════════════════════
  Stream<List<ArtworkModel>> streamApprovedArtworks({String? category}) {
    return _artworks
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => filterVisibleArtworkModels(
              s.docs.map(ArtworkModel.fromFirestore),
              category: category,
              onlyApproved: true,
            ));
  }

  Stream<List<ArtworkModel>> streamVisibleArtworks({String? category}) {
    return _artworks
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => filterVisibleArtworkModels(
              s.docs.map(ArtworkModel.fromFirestore),
              category: category,
              onlyApproved: true,
            ));
  }

  Stream<List<ArtworkModel>> streamAllArtworks() => _artworks
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ArtworkModel.fromFirestore).toList());

  List<ArtworkModel> filterVisibleArtworkModels(
    Iterable<ArtworkModel> artworks, {
    String? category,
    bool onlyApproved = false,
  }) {
    final filtered = artworks.where((artwork) {
      final matchesStatus = onlyApproved
          ? artwork.status == AppConstants.artworkApproved
          : artwork.status == AppConstants.artworkApproved ||
              artwork.status == AppConstants.artworkPending;
      final matchesAvailability = artwork.isAvailable || artwork.isSold;
      final matchesCategory = category == null || artwork.category == category;
      return matchesAvailability && matchesStatus && matchesCategory;
    }).toList();

    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  Stream<List<ArtworkModel>> streamArtistArtworks(String artistId) => _artworks
      .where('artistId', isEqualTo: artistId)
      .snapshots()
      .map((s) {
        final artworks = s.docs.map(ArtworkModel.fromFirestore).toList();
        artworks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return artworks;
      });

  Future<String> addArtwork(ArtworkModel artwork) async {
    final ref = await _artworks.add(artwork.toFirestore());
    return ref.id;
  }

  Future<void> updateArtwork(String id, Map<String, dynamic> data) =>
      _artworks.doc(id).update({...data, 'updatedAt': Timestamp.now()});

  Future<ArtworkModel?> getArtwork(String id) async {
    final doc = await _artworks.doc(id).get();
    return doc.exists ? ArtworkModel.fromFirestore(doc) : null;
  }

  Stream<ArtworkModel?> streamArtwork(String id) => _artworks
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? ArtworkModel.fromFirestore(doc) : null);

  Future<void> deleteArtwork(String id) => _artworks.doc(id).delete();

  Future<void> approveArtwork(String id) =>
      updateArtwork(id, {'status': AppConstants.artworkApproved, 'adminNote': null});

  Future<void> rejectArtwork(String id, String reason) =>
      updateArtwork(id, {'status': AppConstants.artworkRejected, 'adminNote': reason});

  Future<void> incrementViewCount(String id) =>
      _artworks.doc(id).update({'viewCount': FieldValue.increment(1)});

  // ═══════════════════════════════════════════════════════════════════════════
  // ART MATERIALS
  // ═══════════════════════════════════════════════════════════════════════════
  Stream<List<ArtMaterialModel>> streamMaterials({String? category}) {
    final Query<Map<String, dynamic>> query = category == null
        ? _materials.orderBy('createdAt', descending: true)
        : _materials.where('category', isEqualTo: category);

    return query.snapshots().map((snapshot) {
      final materials = snapshot.docs
          .map(ArtMaterialModel.fromFirestore)
          .toList();
      if (category != null) {
        materials.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return materials;
    });
  }

  Stream<List<ArtMaterialModel>> streamAllMaterials() => _materials
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ArtMaterialModel.fromFirestore).toList());

  Future<String> addMaterial(ArtMaterialModel m) async {
    final ref = await _materials.add(m.toFirestore());
    return ref.id;
  }

  Future<void> updateMaterial(String id, Map<String, dynamic> data) =>
      _materials.doc(id).update({...data, 'updatedAt': Timestamp.now()});

  Future<void> deleteMaterial(String id) => _materials.doc(id).delete();

  // ═══════════════════════════════════════════════════════════════════════════
  // CART
  // ═══════════════════════════════════════════════════════════════════════════
  Stream<List<CartItemModel>> streamCart(String userId) => _cart
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((s) {
        final items = s.docs.map(CartItemModel.fromFirestore).toList();
        items.sort((a, b) => a.addedAt.compareTo(b.addedAt));
        return items;
      });

  Future<CartItemModel> addToCart(CartItemModel item) async {
    if (item.itemType == CartItemType.artwork) {
      final artworkDoc = await _artworks.doc(item.itemId).get();
      if (!artworkDoc.exists) {
        throw StateError('This artwork is no longer available.');
      }
      final artwork = ArtworkModel.fromFirestore(artworkDoc);
      if (artwork.isAuction) {
        throw StateError('Auction artworks cannot be added to the cart.');
      }
      if (artwork.isSold || !artwork.isAvailable) {
        throw StateError('This artwork has already been sold.');
      }
    }

    final userCart = await _cart
        .where('userId', isEqualTo: item.userId)
        .get();
    for (final doc in userCart.docs) {
      if (doc.data()['itemId'] != item.itemId) continue;
      final current = CartItemModel.fromFirestore(doc);
      await doc.reference.update({
        'quantity': current.quantity + item.quantity,
      });
      return current.copyWith(
        quantity: current.quantity + item.quantity,
      );
    }

    final doc = await _cart.add(item.toFirestore());
    return item.copyWith(id: doc.id);
  }

  Future<void> updateCartQuantity(String cartItemId, int qty) {
    if (qty <= 0) return _cart.doc(cartItemId).delete();
    return _cart.doc(cartItemId).update({'quantity': qty});
  }

  Future<void> removeFromCart(String cartItemId) =>
      _cart.doc(cartItemId).delete();

  Future<void> clearCart(String userId) async {
    final batch = _db.batch();
    final docs = await _cart.where('userId', isEqualTo: userId).get();
    for (final d in docs.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FAVORITES
  Stream<List<String>> streamFavoriteArtworkIds(String userId) => _favorites
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs
          .map((d) => (d.data()['artworkId'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toList());

  Future<bool> isArtworkFavorited(String userId, String artworkId) async {
    final results = await _favorites
        .where('userId', isEqualTo: userId)
        .where('artworkId', isEqualTo: artworkId)
        .limit(1)
        .get();
    return results.docs.isNotEmpty;
  }

  Future<void> addFavorite(String userId, String artworkId) async {
    final existing = await _favorites
        .where('userId', isEqualTo: userId)
        .where('artworkId', isEqualTo: artworkId)
        .get();
    if (existing.docs.isEmpty) {
      await _favorites.add({
        'userId': userId,
        'artworkId': artworkId,
        'createdAt': Timestamp.now(),
      });
    }
  }

  Future<void> removeFavorite(String userId, String artworkId) async {
    final existing = await _favorites
        .where('userId', isEqualTo: userId)
        .where('artworkId', isEqualTo: artworkId)
        .get();
    final batch = _db.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BIDS
  Stream<List<BidModel>> streamUserBids(String userId) => _bids
      .where('bidderId', isEqualTo: userId)
      .snapshots()
      .map((s) {
        final bids = s.docs.map(BidModel.fromFirestore).toList();
        bids.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return bids;
      });

  Stream<List<BidModel>> streamArtworkBids(String artworkId) => _bids
      .where('artworkId', isEqualTo: artworkId)
      .snapshots()
      .map((s) {
        final bids = s.docs.map(BidModel.fromFirestore).toList();
        bids.sort((a, b) => b.amount.compareTo(a.amount));
        return bids;
      });

  Future<double> getHighestBid(String artworkId) async {
    final snapshot = await _bids.where('artworkId', isEqualTo: artworkId).get();
    final bids = snapshot.docs.map(BidModel.fromFirestore).toList();
    if (bids.isEmpty) return 0;
    bids.sort((a, b) => b.amount.compareTo(a.amount));
    return bids.first.amount;
  }

  Future<void> placeBid(BidModel bid) async {
    final artworkRef = _artworks.doc(bid.artworkId);
    final bidRef = _bids.doc();
    await _db.runTransaction((transaction) async {
      final artworkDoc = await transaction.get(artworkRef);
      if (!artworkDoc.exists) {
        throw StateError('This auction is no longer available.');
      }

      final artwork = ArtworkModel.fromFirestore(artworkDoc);
      final auctionEndAt = artwork.auctionEndAt;
      if (!artwork.isAuction ||
          artwork.status != AppConstants.artworkApproved ||
          artwork.isSold ||
          !artwork.isAvailable ||
          auctionEndAt == null ||
          !auctionEndAt.isAfter(DateTime.now())) {
        throw StateError('This auction has ended or is no longer available.');
      }

      final minimumBid =
          (artwork.currentBid > 0 ? artwork.currentBid : artwork.price) + 1;
      if (bid.amount < minimumBid) {
        throw StateError(
          'The minimum bid is ₱${minimumBid.toStringAsFixed(2)}.',
        );
      }

      transaction.set(bidRef, bid.toFirestore());
      transaction.update(artworkRef, {
        'currentBid': bid.amount,
        'highestBidderId': bid.bidderId,
        'updatedAt': Timestamp.now(),
      });
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // NOTIFICATIONS
  Stream<List<NotificationModel>> streamUserNotifications(String userId) => _notifications
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(NotificationModel.fromFirestore).toList());

  Future<void> addNotification(NotificationModel notification) async {
    await _notifications.add(notification.toFirestore());
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _notifications.doc(notificationId).update({'isRead': true});
  }

  Future<void> deleteNotification(String notificationId) async {
    await _notifications.doc(notificationId).delete();
  }

  Future<void> clearUserNotifications(String userId) async {
    final batch = _db.batch();
    final docs = await _notifications.where('userId', isEqualTo: userId).get();
    for (final doc in docs.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ORDERS
  // ═══════════════════════════════════════════════════════════════════════════
  Future<String> placeOrder(OrderModel order) async {
    final orderRef = _orders.doc();
    final cartDocs = await _cart.where('userId', isEqualTo: order.buyerId).get();
    final artworkRefs = order.items
        .where((item) => item.itemType == 'artwork' && item.itemId.isNotEmpty)
        .map((item) => _artworks.doc(item.itemId))
        .toList();

    await _db.runTransaction((transaction) async {
      final artworkDocs = await Future.wait(
        artworkRefs.map(transaction.get),
      );
      for (final artworkDoc in artworkDocs) {
        if (!artworkDoc.exists) {
          throw StateError('An artwork in this order is no longer available.');
        }
        final artwork = ArtworkModel.fromFirestore(artworkDoc);
        if (artwork.isAuction) {
          throw StateError(
            'Auction artworks must be checked out by the winning bidder.',
          );
        }
        if (artwork.status != AppConstants.artworkApproved ||
            artwork.isSold ||
            !artwork.isAvailable) {
          throw StateError('An artwork in this order is no longer available.');
        }
      }

      transaction.set(orderRef, order.toFirestore());
      for (final artworkRef in artworkRefs) {
        transaction.update(artworkRef, {
          'isAvailable': false,
          'isSold': true,
          'updatedAt': Timestamp.now(),
        });
      }
      for (final doc in cartDocs.docs) {
        transaction.delete(doc.reference);
      }
    });

    return orderRef.id;
  }

  Future<String> placeAuctionOrder(OrderModel order, String artworkId) async {
    if (order.items.length != 1 ||
        order.items.single.itemType != 'artwork' ||
        order.items.single.itemId != artworkId) {
      throw ArgumentError('An auction order must contain only its artwork.');
    }

    final orderRef = _orders.doc();
    final artworkRef = _artworks.doc(artworkId);
    final cartItems = await _cart
        .where('userId', isEqualTo: order.buyerId)
        .where('itemId', isEqualTo: artworkId)
        .get();
    await _db.runTransaction((transaction) async {
      final artworkDoc = await transaction.get(artworkRef);
      if (!artworkDoc.exists) {
        throw StateError('This auction artwork no longer exists.');
      }

      final artwork = ArtworkModel.fromFirestore(artworkDoc);
      final auctionEndAt = artwork.auctionEndAt;
      if (!artwork.isAuction ||
          artwork.status != AppConstants.artworkApproved ||
          auctionEndAt == null ||
          auctionEndAt.isAfter(DateTime.now())) {
        throw StateError('This auction has not ended yet.');
      }
      if (artwork.isSold || !artwork.isAvailable) {
        throw StateError('This auction artwork has already been ordered.');
      }
      if (artwork.highestBidderId != order.buyerId ||
          artwork.currentBid != order.items.single.unitPrice) {
        throw StateError('Only the winning bidder can order this artwork.');
      }

      transaction.set(orderRef, order.toFirestore());
      transaction.update(artworkRef, {
        'isAvailable': false,
        'isSold': true,
        'updatedAt': Timestamp.now(),
      });
      for (final cartItem in cartItems.docs) {
        transaction.delete(cartItem.reference);
      }
    });

    return orderRef.id;
  }

  Stream<List<OrderModel>> streamAllOrders() => _orders
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(OrderModel.fromFirestore).toList());

  Stream<List<OrderModel>> streamBuyerOrders(String userId) => _orders
      .where('buyerId', isEqualTo: userId)
      .snapshots()
      .map((s) {
        final orders = s.docs.map(OrderModel.fromFirestore).toList();
        orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return orders;
      });

  Stream<List<OrderModel>> streamArtistOrders(String artistId) => _orders
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs
          .map(OrderModel.fromFirestore)
          .where((o) => o.items.any((i) => i.artistId == artistId))
          .toList());

  Future<void> updateOrderStatus(String id, String status,
      {String? trackingNumber, String? cancelReason}) async {
    final doc = await _orders.doc(id).get();
    if (!doc.exists) return;

    final order = OrderModel.fromFirestore(doc);
    final oldStatus = order.status;

    final updates = <String, Object?>{
      'status': status,
      'updatedAt': Timestamp.now(),
    };

    if (trackingNumber != null) {
      updates['trackingNumber'] = trackingNumber;
    }
    if (cancelReason != null) {
      updates['cancelReason'] = cancelReason;
    }

    await _orders.doc(id).update(updates);

    if (status == AppConstants.orderDelivered && oldStatus != AppConstants.orderDelivered) {
      await _finalizeDeliveredOrder(order.copyWith(status: status, updatedAt: Timestamp.now().toDate()));
    }
  }

  Future<void> _finalizeDeliveredOrder(OrderModel order) async {
    final now = Timestamp.now();
    final batch = _db.batch();

    for (final item in order.items) {
      final amount = item.subtotal;
      final tx = TransactionModel(
        id: '',
        orderId: order.id,
        buyerId: order.buyerId,
        buyerName: order.buyerName,
        artistId: item.artistId,
        artistName: null,
        amount: amount,
        paymentMethod: order.paymentMethod,
        status: 'completed',
        type: 'sale',
        itemType: item.itemType,
        itemName: item.itemName,
        referenceNumber: null,
        createdAt: DateTime.now(),
      );

      batch.set(_transactions.doc(), tx.toFirestore());

      if (item.itemType == 'artwork' && item.itemId.isNotEmpty) {
        batch.update(_artworks.doc(item.itemId), {
          'isSold': true,
          'isAvailable': false,
          'updatedAt': now,
        });
      }

      if (item.artistId != null && item.artistId!.isNotEmpty) {
        batch.update(_users.doc(item.artistId!), {'totalSales': FieldValue.increment(tx.netAmount)});
      }
    }

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // TRANSACTIONS
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> addTransaction(TransactionModel tx) =>
      _transactions.add(tx.toFirestore());

  Stream<List<TransactionModel>> streamAllTransactions() => _transactions
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(TransactionModel.fromFirestore).toList());

  Stream<List<TransactionModel>> streamBuyerTransactions(String userId) =>
      _transactions
          .where('buyerId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs.map(TransactionModel.fromFirestore).toList());

  Stream<List<TransactionModel>> streamArtistTransactions(String artistId) =>
      _transactions
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((s) => s.docs
              .map(TransactionModel.fromFirestore)
              .where((tx) => tx.artistId == artistId)
              .toList());

  // ═══════════════════════════════════════════════════════════════════════════
  // ADMIN DASHBOARD — real-time combined stats stream
  // ═══════════════════════════════════════════════════════════════════════════
  Stream<Map<String, dynamic>> streamAdminStats() {
    return Stream.periodic(const Duration(seconds: 30)).asyncMap((_) => _fetchStats())
        .startWith(<String, dynamic>{})
        .asyncMap((_) => _fetchStats());
  }

  Future<Map<String, dynamic>> _fetchStats() async {
    final results = await Future.wait([
      _users.get(),
      _artworks.get(),
      _materials.get(),
      _orders.get(),
      _transactions.get(),
    ]);
    final users = results[0].docs;
    final artworks = results[1].docs;
    final materials = results[2].docs;
    final orders = results[3].docs;
    final txs = results[4].docs;

    final totalRevenue = txs.fold<double>(0, (s, d) {
      final platformFeeValue = d.data()['platformFee'];
      if (platformFeeValue != null) {
        return s + (platformFeeValue as num).toDouble();
      }
      final amount = (d.data()['amount'] ?? 0) as num;
      return s + (amount.toDouble() * AppConstants.platformFeeRate);
    });

    return {
      'totalUsers': users.length,
      'totalArtists': users.where((d) => d.data()['role'] == 'artist').length,
      'totalEnthusiasts': users.where((d) => d.data()['role'] == 'enthusiast').length,
      'totalArtworks': artworks.length,
      'totalMaterials': materials.length,
      'totalOrders': orders.length,
      'completedOrders': orders.where((d) => d.data()['status'] == 'delivered').length,
      'pendingOrders': orders.where((d) => d.data()['status'] == 'pending').length,
      'totalSales': totalRevenue,
      'appRevenue': totalRevenue,
    };
  }

  Future<Map<String, dynamic>> getAdminReportData() => _fetchStats();

  // ── Reports aggregation ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> getReportsData({
    required DateTime from,
    required DateTime to,
  }) async {
    final fromTs = Timestamp.fromDate(from);
    final toTs = Timestamp.fromDate(to);

    final results = await Future.wait([
      _orders.where('createdAt', isGreaterThanOrEqualTo: fromTs).where('createdAt', isLessThanOrEqualTo: toTs).get(),
      _transactions.where('createdAt', isGreaterThanOrEqualTo: fromTs).where('createdAt', isLessThanOrEqualTo: toTs).get(),
    ]);

    final orders = results[0].docs;
    final txs = results[1].docs;

    final revenue = txs.fold<double>(0, (s, d) {
      final platformFeeValue = d.data()['platformFee'];
      if (platformFeeValue != null) {
        return s + (platformFeeValue as num).toDouble();
      }
      final amount = (d.data()['amount'] ?? 0) as num;
      return s + (amount.toDouble() * AppConstants.platformFeeRate);
    });

    // Artwork sales map
    final artworkSales = <String, int>{};
    for (final o in orders) {
      final items = (o.data()['items'] as List<dynamic>? ?? []);
      for (final item in items) {
        final name = (item['itemName'] as String?) ?? 'Unknown';
        final quantity = (item['quantity'] as int?) ?? 1;
        artworkSales[name] = (artworkSales[name] ?? 0) + quantity;
      }
    }
    final sortedArtworks = artworkSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Artist sales map
    final artistSales = <String, double>{};
    for (final tx in txs) {
      final name = tx.data()['artistName'] as String? ?? 'Unknown';
      final netAmountValue = tx.data()['netAmount'];
      final netAmount = netAmountValue != null
          ? (netAmountValue as num).toDouble()
          : ((tx.data()['amount'] ?? 0) as num).toDouble() * (1 - AppConstants.platformFeeRate);
      artistSales[name] = (artistSales[name] ?? 0) + netAmount;
    }
    final sortedArtists = artistSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'totalOrders': orders.length,
      'totalRevenue': revenue,
      'completedOrders': orders.where((d) => d.data()['status'] == 'delivered').length,
      'pendingOrders': orders.where((d) => d.data()['status'] == 'pending').length,
      'topArtworks': sortedArtworks.take(5).toList(),
      'topArtists': sortedArtists.take(5).toList(),
      'orders': orders,
      'transactions': txs,
    };
  }
}

// Extension for startWith on Stream
extension StartWithExtension<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}
