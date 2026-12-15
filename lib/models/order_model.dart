import 'package:cloud_firestore/cloud_firestore.dart';

/// A single item within an order
class OrderItemModel {
  final String itemId;
  final String itemType; // 'artwork' | 'material'
  final String itemName;
  final String? itemImageUrl;
  final double unitPrice;
  final int quantity;
  final String? artistId; // for artworks

  const OrderItemModel({
    required this.itemId,
    required this.itemType,
    required this.itemName,
    this.itemImageUrl,
    required this.unitPrice,
    this.quantity = 1,
    this.artistId,
  });

  double get subtotal => unitPrice * quantity;

  factory OrderItemModel.fromMap(Map<String, dynamic> data) {
    return OrderItemModel(
      itemId: data['itemId'] ?? '',
      itemType: data['itemType'] ?? 'artwork',
      itemName: data['itemName'] ?? '',
      itemImageUrl: data['itemImageUrl'],
      unitPrice: (data['unitPrice'] ?? 0).toDouble(),
      quantity: data['quantity'] ?? 1,
      artistId: data['artistId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'itemType': itemType,
      'itemName': itemName,
      'itemImageUrl': itemImageUrl,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'artistId': artistId,
    };
  }
}

/// Shipping address info
class AddressModel {
  final String fullName;
  final String line1;
  final String? line2;
  final String city;
  final String province;
  final String postalCode;
  final String phone;

  const AddressModel({
    required this.fullName,
    required this.line1,
    this.line2,
    required this.city,
    required this.province,
    required this.postalCode,
    required this.phone,
  });

  factory AddressModel.fromMap(Map<String, dynamic> data) {
    return AddressModel(
      fullName: data['fullName'] ?? '',
      line1: data['line1'] ?? '',
      line2: data['line2'],
      city: data['city'] ?? '',
      province: data['province'] ?? '',
      postalCode: data['postalCode'] ?? '',
      phone: data['phone'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'line1': line1,
      'line2': line2,
      'city': city,
      'province': province,
      'postalCode': postalCode,
      'phone': phone,
    };
  }

  String get formatted =>
      '$line1${line2 != null ? ', $line2' : ''}, $city, $province $postalCode';
}

/// A complete order placed by a buyer
class OrderModel {
  final String id;
  final String buyerId;
  final String buyerName;
  final String buyerEmail;
  final List<OrderItemModel> items;
  final AddressModel shippingAddress;
  final String paymentMethod;
  final double subtotal;
  final double platformFee;
  final double shippingFee;
  final double total;
  final String status; // pending | processing | shipped | delivered | cancelled
  final String? trackingNumber;
  final String? cancelReason;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.buyerEmail,
    required this.items,
    required this.shippingAddress,
    required this.paymentMethod,
    required this.subtotal,
    this.platformFee = 0,
    this.shippingFee = 0,
    required this.total,
    this.status = 'pending',
    this.trackingNumber,
    this.cancelReason,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      buyerId: data['buyerId'] ?? '',
      buyerName: data['buyerName'] ?? '',
      buyerEmail: data['buyerEmail'] ?? '',
      items: (data['items'] as List<dynamic>? ?? [])
          .map((e) => OrderItemModel.fromMap(e as Map<String, dynamic>))
          .toList(),
      shippingAddress:
          AddressModel.fromMap(data['shippingAddress'] as Map<String, dynamic>? ?? {}),
      paymentMethod: data['paymentMethod'] ?? '',
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      platformFee: (data['platformFee'] ?? 0).toDouble(),
      shippingFee: (data['shippingFee'] ?? 0).toDouble(),
      total: (data['total'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      trackingNumber: data['trackingNumber'],
      cancelReason: data['cancelReason'],
      notes: data['notes'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'buyerId': buyerId,
      'buyerName': buyerName,
      'buyerEmail': buyerEmail,
      'items': items.map((e) => e.toMap()).toList(),
      'shippingAddress': shippingAddress.toMap(),
      'paymentMethod': paymentMethod,
      'subtotal': subtotal,
      'platformFee': platformFee,
      'shippingFee': shippingFee,
      'total': total,
      'status': status,
      'trackingNumber': trackingNumber,
      'cancelReason': cancelReason,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  OrderModel copyWith({
    String? status,
    String? trackingNumber,
    DateTime? updatedAt,
  }) {
    return OrderModel(
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      buyerEmail: buyerEmail,
      items: items,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
      subtotal: subtotal,
      platformFee: platformFee,
      shippingFee: shippingFee,
      total: total,
      status: status ?? this.status,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      notes: notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
