import 'package:cloud_firestore/cloud_firestore.dart';

class AccountDeletionService {
  static const List<String> _collections = [
    'transactions',
    'categories',
    'budgets',
    'budget_alert_state',
    'reminder_settings',
    'settings',
  ];

  static Future<void> deleteRemoteData(String uid) async {
    final firestore = FirebaseFirestore.instance;
    final userDocument = firestore.collection('users').doc(uid);

    for (final name in _collections) {
      await _deleteCollection(userDocument.collection(name));
    }
    await userDocument.delete();
  }

  static Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final snapshot = await collection.limit(400).get();
      if (snapshot.docs.isEmpty) {
        return;
      }
      final batch = FirebaseFirestore.instance.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
  }
}
