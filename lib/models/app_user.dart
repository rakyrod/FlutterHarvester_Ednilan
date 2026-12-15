import 'package:cloud_firestore/cloud_firestore.dart';

class UserRole {
  static const farmer = 'farmer'; // farmer / rice field owner (User side)
  static const owner = 'owner'; // harvester owner (Admin side)
}

class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final String role;
  final String municipality;
  final String barangay;
  final String mobile;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    this.municipality = '',
    this.barangay = '',
    this.mobile = '',
  });

  bool get isOwner => role == UserRole.owner;

  String get location =>
      [barangay, municipality].where((s) => s.isNotEmpty).join(', ');

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
        uid: uid,
        fullName: m['fullName'] ?? '',
        email: m['email'] ?? '',
        role: m['role'] ?? UserRole.farmer,
        municipality: m['municipality'] ?? '',
        barangay: m['barangay'] ?? '',
        mobile: m['mobile'] ?? '',
      );

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'email': email,
        'role': role,
        'municipality': municipality,
        'barangay': barangay,
        'mobile': mobile,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
