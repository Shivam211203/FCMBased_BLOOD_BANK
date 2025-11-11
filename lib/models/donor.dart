import 'package:cloud_firestore/cloud_firestore.dart';

class Donor {
  final String id;
  final String name;
  final String contactInfo;
  final String bloodType; // e.g., A+, O-, AB+
  final DateTime? lastDonationDate;
  final String userId; // linked to Auth user

  Donor({
    required this.id,
    required this.name,
    required this.contactInfo,
    required this.bloodType,
    required this.userId,
    this.lastDonationDate,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'contactInfo': contactInfo,
        'bloodType': bloodType,
        'lastDonationDate': lastDonationDate != null
            ? Timestamp.fromDate(lastDonationDate!)
            : null,
        'userId': userId,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      };

  static Donor fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Donor(
      id: doc.id,
      name: data['name'] as String? ?? '',
      contactInfo: data['contactInfo'] as String? ?? '',
      bloodType: data['bloodType'] as String? ?? 'O+',
      userId: data['userId'] as String? ?? '',
      lastDonationDate: (data['lastDonationDate'] as Timestamp?)?.toDate(),
    );
  }
}
