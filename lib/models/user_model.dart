import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a VieWArt user (admin, artist, or enthusiast)
class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final String role; // 'admin' | 'artist' | 'enthusiast'
  final String? photoUrl;
  final String? bio;
  final String? phone;
  final String? address;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? password;

  // Artist-specific
  final String? artistStatement;
  final List<String> artStyles;
  final double totalSales;

  const UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.role,
    this.photoUrl,
    this.bio,
    this.phone,
    this.address,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
    this.password,
    this.artistStatement,
    this.artStyles = const [],
    this.totalSales = 0.0,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? '',
      role: data['role'] ?? 'enthusiast',
      photoUrl: data['photoUrl'],
      bio: data['bio'],
      phone: data['phone'],
      address: data['address'],
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      password: data['password'] as String?,
      artistStatement: data['artistStatement'],
      artStyles: List<String>.from(data['artStyles'] ?? []),
      totalSales: (data['totalSales'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'fullName': fullName,
      'role': role,
      'photoUrl': photoUrl,
      'bio': bio,
      'phone': phone,
      'address': address,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'password': password,
      'artistStatement': artistStatement,
      'artStyles': artStyles,
      'totalSales': totalSales,
    };
  }

  UserModel copyWith({
    String? fullName,
    String? photoUrl,
    String? bio,
    String? phone,
    String? address,
    bool? isActive,
    DateTime? updatedAt,
    String? password,
    String? artistStatement,
    List<String>? artStyles,
    double? totalSales,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      fullName: fullName ?? this.fullName,
      role: role,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      password: password ?? this.password,
      artistStatement: artistStatement ?? this.artistStatement,
      artStyles: artStyles ?? this.artStyles,
      totalSales: totalSales ?? this.totalSales,
    );
  }
}
