import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:final_cc/models/app_user.dart';
import 'package:final_cc/models/donor.dart';
import 'package:final_cc/models/blood_stock.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;
  // Stream<List<BloodStock>> stockStream() {
  //   return _db.collection('stock')
  //     .orderBy('expiresAt') // or your field name
  //     .snapshots()
  //     .map((s) => s.docs.map((d) => BloodStock.fromDoc(d)).toList());
  // }
  Stream<List<BloodStock>> stockActiveStream() {
    return _db
        .collection('stock')
        .where('status', whereIn: [
          'available',
          'reserved'
        ]) // adjust if you use other active states
        .orderBy('expiryDate') // field name must match your model
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.docs.map((d) => BloodStock.fromDoc(d)).toList());
  }

  Future<void> deleteStock(String id) {
    // hard delete; alternatively set status to 'expired' if you need history
    return _db.collection('stock').doc(id).delete();
  }

  // Use this to UNDO to the SAME id so you don't double count by creating a new doc id.
  Future<void> restoreStock(BloodStock s) {
    return _db
        .collection('stock')
        .doc(s.id)
        .set(s.toMap(), SetOptions(merge: false));
  }

  // If you aggregate multiple units in one doc, prefer decrement-or-delete:
  Future<void> removeUnitsOrDelete({required String id, int remove = 1}) async {
    final ref = _db.collection('stock').doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final data = snap.data()!;
      final current = (data['quantity'] as num?)?.toInt() ?? 0;
      final next = current - remove;
      if (next <= 0) {
        tx.delete(ref);
      } else {
        tx.update(
            ref, {'quantity': next, 'updatedAt': FieldValue.serverTimestamp()});
      }
    });
  }

  Future<void> createStock(BloodStock s) {
    // if you use custom id: .doc(s.id).set(...)
    return _db.collection('stock').add(s.toMap());
  }

  // Users
  Future<AppUser?> getOrCreateUser(fb_auth.User fbUser) async {
    final ref = _db.collection('users').doc(fbUser.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      final appUser = AppUser(
        id: fbUser.uid,
        email: fbUser.email ?? '',
        displayName: fbUser.displayName,
        role: UserRole.donor, // default role
        createdAt: DateTime.now(),
      );
      await ref.set(appUser.toMap());
      return appUser;
    }
    return AppUser.fromDoc(snap);
  }

  Future<void> updateUserRole(String uid, UserRole role) async {
    await _db.collection('users').doc(uid).update({'role': role.name});
  }

  Future<void> setUser(
    String uid, {
    required String email,
    String? displayName,
    required UserRole role,
  }) async {
    await _db.collection('users').doc(uid).set({
      'email': email,
      'displayName': displayName,
      'role': role.name,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));
  }

  Stream<AppUser> watchUser(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => AppUser.fromDoc(doc));
  }

  // Donors
  Future<void> addDonor(Donor donor) async {
    await _db.collection('donors').add(donor.toMap());
  }

  Stream<List<Donor>> donorsStream() {
    return _db
        .collection('donors')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Donor.fromDoc).toList());
  }

  Future<Donor?> getDonorByUserId(String userId) async {
    final q = await _db
        .collection('donors')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();
    if (q.docs.isEmpty) return null;
    return Donor.fromDoc(q.docs.first);
  }

  Future<Donor> upsertDonorForUser({
    required String userId,
    required String name,
    required String contactInfo,
    required String bloodType,
    DateTime? lastDonationDate,
  }) async {
    // Try to find existing donor by userId
    final existing = await _db
        .collection('donors')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();
    final data = {
      'name': name,
      'contactInfo': contactInfo,
      'bloodType': bloodType,
      'lastDonationDate': lastDonationDate != null
          ? Timestamp.fromDate(lastDonationDate)
          : null,
      'userId': userId,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };
    if (existing.docs.isEmpty) {
      // Use uid as document id for stability going forward
      final ref = _db.collection('donors').doc(userId);
      await ref.set({
        ...data,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
      final doc = await ref.get();
      return Donor.fromDoc(doc);
    } else {
      final ref = existing.docs.first.reference;
      await ref.set(data, SetOptions(merge: true));
      final doc = await ref.get();
      return Donor.fromDoc(doc);
    }
  }

  Future<void> updateDonorFieldsById(
      String donorId, Map<String, dynamic> fields) async {
    await _db.collection('donors').doc(donorId).set({
      ...fields,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));
  }

  Stream<List<Donor>> userDonorsStream(String userId) {
    // Avoid composite index requirement on web by not ordering with a different field
    // than the equality filter. If you need ordering, add a composite index in Firebase.
    return _db
        .collection('donors')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((s) => s.docs.map(Donor.fromDoc).toList());
  }

  // Blood Stock
  Future<void> addBloodStock(BloodStock stock) async {
    await _db.collection('blood_stock').add(stock.toMap());
  }

  Stream<List<BloodStock>> stockStream({String? bloodType}) {
    // Use a simple index-friendly query to avoid composite index requirements on web.
    // We only order by expiryDate and optionally filter by bloodType.
    Query<Map<String, dynamic>> q =
        _db.collection('blood_stock').orderBy('expiryDate');
    if (bloodType != null && bloodType.isNotEmpty) {
      q = q.where('bloodType', isEqualTo: bloodType);
    }
    return q.snapshots().map((s) => s.docs.map(BloodStock.fromDoc).toList());
  }

  Stream<List<BloodStock>> nearExpiryStream({int withinDays = 7}) {
    final now = DateTime.now();
    final until = now.add(Duration(days: withinDays));
    return _db
        .collection('blood_stock')
        .where('expiryDate', isGreaterThan: Timestamp.fromDate(now))
        .where('expiryDate', isLessThanOrEqualTo: Timestamp.fromDate(until))
        .where('status', isEqualTo: 'available')
        .orderBy('expiryDate')
        .snapshots()
        .map((s) => s.docs.map(BloodStock.fromDoc).toList());
  }
}
