import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/format.dart';

class Availability {
  static const free = 'free';
  static const booked = 'booked';
}

class Harvester {
  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerMobile;
  final String name;
  final double ratePerHectare;
  final bool operatorIncluded;
  final String municipality;
  final String barangay;
  final String description;
  final String photoUrl;

  /// "2026-12-03" -> "free" | "booked"
  final Map<String, String> availability;

  const Harvester({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerMobile,
    required this.name,
    required this.ratePerHectare,
    required this.operatorIncluded,
    required this.municipality,
    required this.barangay,
    required this.description,
    required this.photoUrl,
    required this.availability,
  });

  String get location =>
      [barangay, municipality].where((s) => s.isNotEmpty).join(', ');

  bool isBookedOn(DateTime day) =>
      availability[dateKey(day)] == Availability.booked;

  /// Dates from today onward, sorted. Value is true when booked.
  List<MapEntry<DateTime, bool>> upcomingDates() {
    final today = dateOnly(DateTime.now());
    final list = <MapEntry<DateTime, bool>>[];
    availability.forEach((key, value) {
      final d = parseDateKey(key);
      if (d != null && !d.isBefore(today)) {
        list.add(MapEntry(d, value == Availability.booked));
      }
    });
    list.sort((a, b) => a.key.compareTo(b.key));
    return list;
  }

  /// "Booked Dec 2" when the next listed date is booked, otherwise null
  /// (shown as "Available").
  String? get bookedLabel {
    final up = upcomingDates();
    if (up.isNotEmpty && up.first.value) return 'Booked ${shortDate(up.first.key)}';
    return null;
  }

  factory Harvester.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    final raw = (m['availability'] as Map?) ?? const {};
    return Harvester(
      id: doc.id,
      ownerId: m['ownerId'] ?? '',
      ownerName: m['ownerName'] ?? '',
      ownerMobile: m['ownerMobile'] ?? '',
      name: m['name'] ?? '',
      ratePerHectare: (m['ratePerHectare'] as num?)?.toDouble() ?? 0,
      operatorIncluded: m['operatorIncluded'] ?? true,
      municipality: m['municipality'] ?? '',
      barangay: m['barangay'] ?? '',
      description: m['description'] ?? '',
      photoUrl: m['photoUrl'] ?? '',
      availability: raw.map((k, v) => MapEntry(k.toString(), v.toString())),
    );
  }
}
