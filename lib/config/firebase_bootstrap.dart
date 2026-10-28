import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:mizanaa/firebase_options.dart';

class FirebaseBootstrap {
  static bool _available = false;
  static String? _error;

  static bool get isAvailable => _available;
  static String? get error => _error;

  static Future<void> initialize() async {
    if (_available) {
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        if (DefaultFirebaseOptions.isConfigured) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        } else {
          await Firebase.initializeApp();
        }
      }
      _available = true;
      _error = null;
      debugPrint('[firebase] initialized');
    } catch (error, stackTrace) {
      _available = false;
      _error = error.toString();
      debugPrint('[firebase] initialization failed: $error\n$stackTrace');
    }
  }
}
