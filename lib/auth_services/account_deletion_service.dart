import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AccountDeletionService {
  static const List<String> _requiredCollections = [
    'transactions',
    'categories',
    'settings',
    'recurring_transactions',
    'recurring_occurrences',
  ];

  static const List<String> _optionalCollections = [
    'budgets',
    'budget_alert_state',
    'reminder_settings',
  ];

  static Future<void> deleteRemoteData(String uid) async {
    final firestore = FirebaseFirestore.instance;
    final userDocument = firestore.collection('users').doc(uid);

    for (final name in _requiredCollections) {
      await _deleteCollection(userDocument.collection(name));
    }

    for (final name in _optionalCollections) {
      try {
        await _deleteCollection(userDocument.collection(name));
      } on FirebaseException catch (error) {
        if (error.code == 'permission-denied' || error.code == 'not-found') {
          debugPrint('Skipping optional collection $name: ${error.code}');
          continue;
        }
        rethrow;
      }
    }

    try {
      await userDocument.delete().timeout(const Duration(seconds: 20));
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' || error.code == 'not-found') {
        debugPrint('Skipping user document delete: ${error.code}');
        return;
      }
      rethrow;
    }
  }

  static Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final snapshot = await collection
          .limit(400)
          .get()
          .timeout(const Duration(seconds: 20));
      if (snapshot.docs.isEmpty) {
        return;
      }
      final batch = FirebaseFirestore.instance.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit().timeout(const Duration(seconds: 20));
    }
  }
}
