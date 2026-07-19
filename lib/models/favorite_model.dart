import 'package:cloud_firestore/cloud_firestore.dart';

/// A favorite mapping between a user and an artwork.
class FavoriteModel {
  final String id;
  final String userId;
  final String artworkId;
  final DateTime createdAt;

  const FavoriteModel({
    required this.id,
    required this.userId,
    required this.artworkId,
    required this.createdAt,
  });

  factory FavoriteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FavoriteModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      artworkId: data['artworkId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'artworkId': artworkId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
