import 'package:cloud_firestore/cloud_firestore.dart';

/// A bid placed by an enthusiast on an auction artwork.
class BidModel {
  final String id;
  final String artworkId;
  final String artworkTitle;
  final String bidderId;
  final String bidderName;
  final double amount;
  final DateTime createdAt;

  const BidModel({
    required this.id,
    required this.artworkId,
    required this.artworkTitle,
    required this.bidderId,
    required this.bidderName,
    required this.amount,
    required this.createdAt,
  });

  factory BidModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BidModel(
      id: doc.id,
      artworkId: data['artworkId'] ?? '',
      artworkTitle: data['artworkTitle'] ?? '',
      bidderId: data['bidderId'] ?? '',
      bidderName: data['bidderName'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'artworkId': artworkId,
      'artworkTitle': artworkTitle,
      'bidderId': bidderId,
      'bidderName': bidderName,
      'amount': amount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
