import 'package:cloud_firestore/cloud_firestore.dart';

class ArtMaterialModel {
  final String id;
  final String name;
  final String description;
  final double price;
  final int stockQuantity;
  final String brand;
  final String category;
  final String? sku;
  final List<String> imageUrls;
  final bool isAvailable;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ArtMaterialModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stockQuantity,
    required this.brand,
    required this.category,
    this.sku,
    this.imageUrls = const [],
    this.isAvailable = true,
    required this.createdAt,
    this.updatedAt,
  });

  factory ArtMaterialModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ArtMaterialModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      stockQuantity: data['stockQuantity'] ?? 0,
      brand: data['brand'] ?? '',
      category: data['category'] ?? '',
      sku: data['sku'],
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      isAvailable: data['isAvailable'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  factory ArtMaterialModel.fromMap(Map<String, dynamic> data) {
    return ArtMaterialModel(
      id: data['id'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      stockQuantity: data['stockQuantity'] ?? 0,
      brand: data['brand'] ?? '',
      category: data['category'] ?? '',
      sku: data['sku'],
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      isAvailable: data['isAvailable'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'stockQuantity': stockQuantity,
      'brand': brand,
      'category': category,
      'sku': sku,
      'imageUrls': imageUrls,
      'isAvailable': isAvailable,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  ArtMaterialModel copyWith({
    String? name,
    String? description,
    double? price,
    int? stockQuantity,
    String? brand,
    String? category,
    String? sku,
    List<String>? imageUrls,
    bool? isAvailable,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ArtMaterialModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      sku: sku ?? this.sku,
      imageUrls: imageUrls ?? this.imageUrls,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
