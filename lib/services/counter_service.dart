import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';

/// Service untuk mengelola counter dan auto-increment nomor pesanan
/// Format nomor pesanan: DL-0001, DL-0002, dst.
class CounterService {
  final FirebaseFirestore _firestore;

  CounterService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Generate nomor pesanan berikutnya secara atomik
  Future<String> getNextOrderNumber() async {
    final counterRef = _firestore.collection('counters').doc('orders');

    return _firestore.runTransaction<String>((transaction) async {
      final snapshot = await transaction.get(counterRef);

      int nextNumber = 1;
      if (snapshot.exists) {
        final data = snapshot.data();
        final currentNumber = (data?['last_number'] ?? 0) as int;
        nextNumber = currentNumber + 1;
        transaction.update(counterRef, {
          'last_number': nextNumber,
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(counterRef, {
          'last_number': 1,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      final formattedNumber = nextNumber.toString().padLeft(4, '0');
      return '${FirebaseConfig.orderIdPrefix}-$formattedNumber';
    });
  }
}
