import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String? photoUrl;
  final String role;
  final String language;
  final bool suspended;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.username,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.role = 'farmer',
    this.language = 'en',
    this.suspended = false,
    required this.createdAt,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      fullName: data['fullName'] ?? '',
      username: data['username'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      photoUrl: data['photoUrl'],
      role: data['role'] ?? 'farmer',
      language: data['language'] ?? 'en',
      suspended: data['suspended'] ?? false,
      createdAt: _parseDate(data['createdAt']),
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try { return DateTime.parse(value); } catch (_) {}
    }
    return DateTime.now();
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'username': username,
      'email': email,
      'phone': phone,
      'photoUrl': photoUrl,
      'role': role,
      'language': language,
      'suspended': suspended,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
