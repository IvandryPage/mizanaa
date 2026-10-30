import 'package:flutter/material.dart';

import 'package:mizanaa/config/firebase_bootstrap.dart';
import 'package:mizanaa/utils/constants.dart';

class FirebaseSetupRequired extends StatelessWidget {
  const FirebaseSetupRequired({super.key});

  @override
  Widget build(BuildContext context) {
    final error = FirebaseBootstrap.error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: Colors.indigo),
                const SizedBox(height: 16),
                Text(
                  'Firebase setup required',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Mizanaa requires a Firebase project for sign-in and sync.',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Wire Firebase through the native Android setup, or run '
                  'the app with the following dart-defines:',
                ),
                const SizedBox(height: 8),
                SelectableText(
                  '--dart-define=FIREBASE_API_KEY=...\n'
                  '--dart-define=FIREBASE_APP_ID=...\n'
                  '--dart-define=FIREBASE_MESSAGING_SENDER_ID=...\n'
                  '--dart-define=FIREBASE_PROJECT_ID=...\n'
                  '--dart-define=GOOGLE_SERVER_CLIENT_ID=...',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: AppTextSize.caption,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    error,
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: AppTextSize.caption,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
