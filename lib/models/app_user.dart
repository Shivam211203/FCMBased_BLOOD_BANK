import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { admin, staff, donor }

class AppUser {
  final String id;
  final String email;
  final String? displayName;
  final UserRole role;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.email,
    required this.role,
    this.displayName,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'email': email,
        'displayName': displayName,
        'role': role.name,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  static AppUser fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final roleStr = (data['role'] as String?) ?? 'donor';
    final role = UserRole.values.firstWhere(
      (e) => e.name == roleStr,
      orElse: () => UserRole.donor,
    );
    return AppUser(
      id: doc.id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String?,
      role: role,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
