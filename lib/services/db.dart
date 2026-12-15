import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/harvester.dart';
import '../models/rental.dart';
import '../utils/format.dart';

/// All Cloud Firestore reads and writes live here.
///
/// Collections:
///   users/{uid}            profile + role (farmer | owner)
///   harvesters/{id}        machines posted by owners
///   rentals/{id}           rent requests (pending -> approved -> done, or declined)
///   ratings/{rentalId}     farmer's rating of the owner after a Done rental
///
/// Queries only use equality filters and are sorted on the phone, so no
/// composite indexes are needed.
class Db {
  static final FirebaseFirestore _fs = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get users =>
      _fs.collection('users');
  static CollectionReference<Map<String, dynamic>> get harvesters =>
      _fs.collection('harvesters');
  static CollectionReference<Map<String, dynamic>> get rentals =>
      _fs.collection('rentals');
  static CollectionReference<Map<String, dynamic>> get ratings =>
      _fs.collection('ratings');

  // ---------------- Users ----------------

  static Future<AppUser?> getUser(String uid) async {
    final doc = await users.doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(doc.id, doc.data()!);
  }

  static Future<void> saveUser(AppUser user) =>
      users.doc(user.uid).set(user.toMap());

  // ---------------- Harvesters (Rent subsystem) ----------------

  static Stream<List<Harvester>> allHarvesters() =>
      harvesters.snapshots().map((s) {
        final list = s.docs.map(Harvester.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  static Stream<List<Harvester>> ownerHarvesters(String ownerId) => harvesters
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map((s) {
        final list = s.docs.map(Harvester.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  static Stream<Harvester?> harvester(String id) => harvesters
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Harvester.fromDoc(d) : null);

  static Future<void> addHarvester(Map<String, dynamic> data) => harvesters.add({
        ...data,
        'availability': <String, String>{},
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> updateHarvester(String id, Map<String, dynamic> data) =>
      harvesters.doc(id).update({...data, 'updatedAt': FieldValue.serverTimestamp()});

  static Future<void> deleteHarvester(String id) => harvesters.doc(id).delete();

  static Future<void> setAvailability(String id, Map<String, String> dates) =>
      harvesters.doc(id).update({'availability': dates});

  // ---------------- Rentals (Rent Status subsystem) ----------------

  static Future<void> createRental(Rental r) => rentals.add(r.toNewMap());

  static List<Rental> _sortedRentals(QuerySnapshot<Map<String, dynamic>> s) {
    final list = s.docs.map(Rental.fromDoc).toList();
    list.sort((a, b) {
      final byDate = b.harvestDate.compareTo(a.harvestDate);
      if (byDate != 0) return byDate;
      return (b.createdAt ?? DateTime(2100)).compareTo(a.createdAt ?? DateTime(2100));
    });
    return list;
  }

  static Stream<List<Rental>> farmerRentals(String farmerId) => rentals
      .where('farmerId', isEqualTo: farmerId)
      .snapshots()
      .map(_sortedRentals);

  static Stream<List<Rental>> ownerRentals(String ownerId) => rentals
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map(_sortedRentals);

  /// Approves a pending request and marks its date as Booked on the harvester.
  /// Fails if another rental already booked that date.
  static Future<void> approveRental(Rental r) async {
    final rentalRef = rentals.doc(r.id);
    final harvesterRef = harvesters.doc(r.harvesterId);

    // Quick check first so the owner gets a clear message.
    final h = await harvesterRef.get();
    final avail = (h.data()?['availability'] as Map?) ?? const {};
    if (avail[r.dateKeyValue] == Availability.booked) {
      throw StateError(
          '${r.harvesterName} is already booked on ${longDate(r.harvestDate)}. '
          'Decline this request or free that date first.');
    }

    final batch = _fs.batch();
    batch.update(rentalRef, {
      'status': RentalStatus.approved,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (h.exists) {
      batch.update(harvesterRef, {'availability.${r.dateKeyValue}': Availability.booked});
    }
    await batch.commit();
  }

  static Future<void> declineRental(Rental r) => rentals.doc(r.id).update({
        'status': RentalStatus.declined,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Marking Done is what adds the rental's total to the owner's income.
  static Future<void> markDone(Rental r) => rentals.doc(r.id).update({
        'status': RentalStatus.done,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------------- Ratings ----------------

  static Future<void> rateOwner(Rental r, int stars, String comment) async {
    final batch = _fs.batch();
    batch.set(ratings.doc(r.id), {
      'ownerId': r.ownerId,
      'farmerId': r.farmerId,
      'farmerName': r.farmerName,
      'harvesterId': r.harvesterId,
      'stars': stars,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(rentals.doc(r.id), {'rated': true, 'rating': stars});
    await batch.commit();
  }

  static Stream<RatingSummary> ownerRating(String ownerId) => ratings
          .where('ownerId', isEqualTo: ownerId)
          .snapshots()
          .map((s) {
        if (s.docs.isEmpty) return const RatingSummary(0, 0);
        final total = s.docs.fold<int>(
            0, (sum, d) => sum + ((d.data()['stars'] as num?)?.toInt() ?? 0));
        return RatingSummary(total / s.docs.length, s.docs.length);
      });
}
