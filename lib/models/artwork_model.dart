import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an artwork listing on VieWArt
class ArtworkModel {
  final String id;
  final String artistId;
  final String artistName;
  final String? artistPhotoUrl;
  final String title;
  final String description;
  final String category;
  final String medium;
  final double price;
  final List<String> imageUrls;
  final String status; // 'pending' | 'approved' | 'rejected'
  final bool isAvailable;
  final bool isSold;
  final bool isAuction;
  final DateTime? auctionEndAt;
  final double currentBid;
  final String? highestBidderId;
  final int viewCount;
  final double? width;
  final double? height;
  final String? dimensions;
  final int? yearCreated;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? adminNote;

  const ArtworkModel({
    required this.id,
    required this.artistId,
    required this.artistName,
    this.artistPhotoUrl,
    required this.title,
    required this.description,
    required this.category,
    required this.medium,
    required this.price,
    required this.imageUrls,
    this.status = 'pending',
    this.isAvailable = true,
    this.isSold = false,
    this.isAuction = false,
    this.auctionEndAt,
    this.currentBid = 0,
    this.highestBidderId,
    this.viewCount = 0,
    this.width,
    this.height,
    this.dimensions,
    this.yearCreated,
    this.tags = const [],
    required this.createdAt,
    this.updatedAt,
    this.adminNote,
  });

  factory ArtworkModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ArtworkModel(
      id: doc.id,
      artistId: data['artistId'] ?? '',
      artistName: data['artistName'] ?? '',
      artistPhotoUrl: data['artistPhotoUrl'],
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      medium: data['medium'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      status: data['status'] ?? 'pending',
      isAvailable: data['isAvailable'] ?? true,
      isSold: data['isSold'] ?? false,
      isAuction: data['isAuction'] ?? false,
      auctionEndAt: (data['auctionEndAt'] as Timestamp?)?.toDate(),
      currentBid: (data['currentBid'] ?? 0).toDouble(),
      highestBidderId: data['highestBidderId'],
      viewCount: data['viewCount'] ?? 0,
      width: data['width']?.toDouble(),
      height: data['height']?.toDouble(),
      dimensions: data['dimensions'],
      yearCreated: data['yearCreated'],
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      adminNote: data['adminNote'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'artistId': artistId,
      'artistName': artistName,
      'artistPhotoUrl': artistPhotoUrl,
      'title': title,
      'description': description,
      'category': category,
      'medium': medium, 
      'price': price,
      'imageUrls': imageUrls,
      'status': status,
      'isAvailable': isAvailable,
      'isSold': isSold,
      'isAuction': isAuction,
      'auctionEndAt': auctionEndAt != null ? Timestamp.fromDate(auctionEndAt!) : null,
      'currentBid': currentBid,
      'highestBidderId': highestBidderId,
      'viewCount': viewCount,
      'width': width,
      'height': height,
      'dimensions': dimensions,
      'yearCreated': yearCreated,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'adminNote': adminNote,
    };
  }

  ArtworkModel copyWith({
    String? title,
    String? description,
    String? category,
    String? medium,
    double? price,
    List<String>? imageUrls,
    String? status,
    bool? isAvailable,
    bool? isSold,
    bool? isAuction,
    DateTime? auctionEndAt,
    double? currentBid,
    String? highestBidderId,
    int? viewCount,
    String? adminNote,
    DateTime? updatedAt,
  }) {
    return ArtworkModel(
      id: id,
      artistId: artistId,
      artistName: artistName,
      artistPhotoUrl: artistPhotoUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      medium: medium ?? this.medium,
      price: price ?? this.price,
      imageUrls: imageUrls ?? this.imageUrls,
      status: status ?? this.status,
      isAvailable: isAvailable ?? this.isAvailable,
      isSold: isSold ?? this.isSold,
      isAuction: isAuction ?? this.isAuction,
      auctionEndAt: auctionEndAt ?? this.auctionEndAt,
      currentBid: currentBid ?? this.currentBid,
      highestBidderId: highestBidderId ?? this.highestBidderId,
      viewCount: viewCount ?? this.viewCount,
      width: width,
      height: height,
      dimensions: dimensions,
      yearCreated: yearCreated,
      tags: tags,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      adminNote: adminNote ?? this.adminNote,
    );
  }
}
