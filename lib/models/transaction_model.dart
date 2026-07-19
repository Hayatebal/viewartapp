import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/constants.dart';

/// Financial transaction record
class TransactionModel {
  final String id;
  final String orderId;
  final String buyerId;
  final String buyerName;
  final String? artistId; // for artwork sales
  final String? artistName;
  final double amount;
  final double platformFee; // VieWArt's commission
  final double netAmount; // amount after fee
  final String paymentMethod;
  final String status; // 'completed' | 'pending' | 'failed' | 'refunded'
  final String type; // 'sale' | 'purchase' | 'refund'
  final String itemType; // 'artwork' | 'material'
  final String itemName;
  final String? referenceNumber;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.orderId,
    required this.buyerId,
    required this.buyerName,
    this.artistId,
    this.artistName,
    required this.amount,
    double? platformFee,
    double? netAmount,
    required this.paymentMethod,
    this.status = 'completed',
    required this.type,
    required this.itemType,
    required this.itemName,
    this.referenceNumber,
    required this.createdAt,
  })  : platformFee = platformFee ?? double.parse((amount * AppConstants.platformFeeRate).toStringAsFixed(2)),
        netAmount = netAmount ?? double.parse((amount - (platformFee ?? (amount * AppConstants.platformFeeRate))).toStringAsFixed(2));

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id,
      orderId: data['orderId'] ?? '',
      buyerId: data['buyerId'] ?? '',
      buyerName: data['buyerName'] ?? '',
      artistId: data['artistId'],
      artistName: data['artistName'],
      amount: (data['amount'] ?? 0).toDouble(),
      platformFee: (data['platformFee'] ?? 0).toDouble(),
      netAmount: (data['netAmount'] ?? 0).toDouble(),
      paymentMethod: data['paymentMethod'] ?? '',
      status: data['status'] ?? 'completed',
      type: data['type'] ?? 'purchase',
      itemType: data['itemType'] ?? 'artwork',
      itemName: data['itemName'] ?? '',
      referenceNumber: data['referenceNumber'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'buyerId': buyerId,
      'buyerName': buyerName,
      'artistId': artistId,
      'artistName': artistName,
      'amount': amount,
      'platformFee': platformFee,
      'netAmount': netAmount,
      'paymentMethod': paymentMethod,
      'status': status,
      'type': type,
      'itemType': itemType,
      'itemName': itemName,
      'referenceNumber': referenceNumber,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
