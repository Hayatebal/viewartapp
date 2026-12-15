import 'package:cloud_firestore/cloud_firestore.dart';

/// Item type enum
enum CartItemType { artwork, material }

/// A single item in a user's cart
class CartItemModel {
  final String id;
  final String userId;
  final String itemId; // artwork or material ID
  final CartItemType itemType;
  final String itemName;
  final String? itemImageUrl;
  final double unitPrice;
  final int quantity;
  final String? artistId;
  final DateTime addedAt;

  const CartItemModel({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.itemType,
    required this.itemName,
    this.itemImageUrl,
    required this.unitPrice,
    this.quantity = 1,
    this.artistId,
    required this.addedAt,
  });

  double get subtotal => unitPrice * quantity;

  factory CartItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CartItemModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      itemId: data['itemId'] ?? '',
      itemType: data['itemType'] == 'artwork'
          ? CartItemType.artwork
          : CartItemType.material,
      itemName: data['itemName'] ?? '',
      itemImageUrl: data['itemImageUrl'],
      unitPrice: (data['unitPrice'] ?? 0).toDouble(),
      quantity: data['quantity'] ?? 1,
      artistId: data['artistId'] as String?,
      addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'itemId': itemId,
      'itemType': itemType == CartItemType.artwork ? 'artwork' : 'material',
      'itemName': itemName,
      'itemImageUrl': itemImageUrl,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'artistId': artistId,
      'addedAt': Timestamp.fromDate(addedAt),
    };
  }

  CartItemModel copyWith({String? id, int? quantity, String? artistId}) {
    return CartItemModel(
      id: id ?? this.id,
      userId: userId,
      itemId: itemId,
      itemType: itemType,
      itemName: itemName,
      itemImageUrl: itemImageUrl,
      unitPrice: unitPrice,
      quantity: quantity ?? this.quantity,
      artistId: artistId ?? this.artistId,
      addedAt: addedAt,
    );
  }
}
