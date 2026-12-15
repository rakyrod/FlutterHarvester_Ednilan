import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/format.dart';

class RentalStatus {
  static const pending = 'pending';
  static const approved = 'approved';
  static const declined = 'declined';
  static const done = 'done';

  static String label(String s) {
    switch (s) {
      case pending:
        return 'Pending';
      case approved:
        return 'Approved';
      case declined:
        return 'Declined';
      case done:
        return 'Done';
    }
    return s;
  }
}

class Rental {
  final String id;
  final String farmerId;
  final String farmerName;
  final String ownerId;
  final String harvesterId;
  final String harvesterName;
  final double ratePerHectare;
  final String municipality;
  final String barangay;
  final double fieldSize;
  final DateTime harvestDate;
  final String notes;
  final double total;
  final String status;
  final DateTime? createdAt;
  final bool rated;
  final int? rating;

  const Rental({
    this.id = '',
    required this.farmerId,
    required this.farmerName,
    required this.ownerId,
    required this.harvesterId,
    required this.harvesterName,
    required this.ratePerHectare,
    required this.municipality,
    required this.barangay,
    required this.fieldSize,
    required this.harvestDate,
    required this.notes,
    required this.total,
    this.status = RentalStatus.pending,
    this.createdAt,
    this.rated = false,
    this.rating,
  });

  String get dateKeyValue => dateKey(harvestDate);

  String get location =>
      [barangay, municipality].where((s) => s.isNotEmpty).join(', ');

  factory Rental.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return Rental(
      id: doc.id,
      farmerId: m['farmerId'] ?? '',
      farmerName: m['farmerName'] ?? '',
      ownerId: m['ownerId'] ?? '',
      harvesterId: m['harvesterId'] ?? '',
      harvesterName: m['harvesterName'] ?? '',
      ratePerHectare: (m['ratePerHectare'] as num?)?.toDouble() ?? 0,
      municipality: m['municipality'] ?? '',
      barangay: m['barangay'] ?? '',
      fieldSize: (m['fieldSize'] as num?)?.toDouble() ?? 0,
      harvestDate:
          (m['harvestDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notes: m['notes'] ?? '',
      total: (m['total'] as num?)?.toDouble() ?? 0,
      status: m['status'] ?? RentalStatus.pending,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      rated: m['rated'] ?? false,
      rating: (m['rating'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toNewMap() => {
        'farmerId': farmerId,
        'farmerName': farmerName,
        'ownerId': ownerId,
        'harvesterId': harvesterId,
        'harvesterName': harvesterName,
        'ratePerHectare': ratePerHectare,
        'municipality': municipality,
        'barangay': barangay,
        'fieldSize': fieldSize,
        'harvestDate': Timestamp.fromDate(dateOnly(harvestDate)),
        'dateKey': dateKeyValue,
        'notes': notes,
        'total': total,
        'status': RentalStatus.pending,
        'rated': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
}

class RatingSummary {
  final double average;
  final int count;
  const RatingSummary(this.average, this.count);
}
