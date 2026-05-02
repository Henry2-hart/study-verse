import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool isAdmin;
  final DateTime? createdAt;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.isAdmin,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      // 'isAdmin' intentionally omitted when creating/updating user documents
      // to avoid setting admin privileges on user registration. Admin status
      // should be set through a separate admin workflow.
      'createdAt': createdAt ?? DateTime.now(),
    };
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    DateTime? createdAt;
    final createdAtValue = map['createdAt'];
    if (createdAtValue is DateTime) {
      createdAt = createdAtValue;
    } else if (createdAtValue is Timestamp) {
      createdAt = createdAtValue.toDate();
    } else if (createdAtValue is String) {
      createdAt = DateTime.tryParse(createdAtValue);
    }

    return UserProfile(
      uid: uid,
      email: (map['email'] ?? '') as String,
      displayName: map['displayName'] as String?,
      photoUrl: map['photoUrl'] as String?,
      isAdmin: (map['isAdmin'] ?? false) as bool,
      createdAt: createdAt,
    );
  }
}
