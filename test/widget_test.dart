import 'package:expense_tracker/database_management/shared_preferences_services.dart';
import 'package:expense_tracker/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MyApp builds without throwing', (WidgetTester tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await sharedPrefs.sharePrefsInit();
    sharedPrefs.initSettings();
    sharedPrefs.setItems(setCategoriesToDefault: false);
    sharedPrefs.getCurrency();
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Firebase setup required'), findsOneWidget);
  });
}
