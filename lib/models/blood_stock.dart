import 'package:cloud_firestore/cloud_firestore.dart';

enum BloodUnitStatus { available, reserved, expired }

class BloodStock {
  final String id;
  final String bloodType; // e.g., A+, O-, AB+
  final int quantity; // units
  final DateTime collectionDate;
  final DateTime expiryDate;
  final String? donorId;
  final BloodUnitStatus status;

  BloodStock({
    required this.id,
    required this.bloodType,
    required this.quantity,
    required this.collectionDate,
    required this.expiryDate,
    this.donorId,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
        'bloodType': bloodType,
        'quantity': quantity,
        'collectionDate': Timestamp.fromDate(collectionDate),
        'expiryDate': Timestamp.fromDate(expiryDate),
        'donorId': donorId,
        'status': status.name,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      };

  static BloodStock fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final st = (data['status'] as String?) ?? 'available';
    final status = BloodUnitStatus.values.firstWhere(
      (e) => e.name == st,
      orElse: () => BloodUnitStatus.available,
    );
    return BloodStock(
      id: doc.id,
      bloodType: data['bloodType'] as String? ?? 'O+',
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      collectionDate:
          (data['collectionDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiryDate:
          (data['expiryDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      donorId: data['donorId'] as String?,
      status: status,
    );
  }
}
