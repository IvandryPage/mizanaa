import 'dart:async';

import 'package:mizanaa/screens/auth/auth_gate.dart';
import 'package:mizanaa/widgets/lockscreen.dart';
import 'package:mizanaa/config/firebase_bootstrap.dart';
import 'package:mizanaa/services/exchange_rate_service.dart';
import 'package:mizanaa/services/notifications/notification_service.dart';
import 'package:mizanaa/services/recurring_transaction_service.dart';
import 'package:mizanaa/screens/transactions/recurring_transactions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app_lock/flutter_app_lock.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';

import 'package:mizanaa/localization/app_localization.dart';
import 'package:mizanaa/state/provider.dart';
import 'package:mizanaa/utils/constants.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint(
          'FlutterError: ${details.exceptionAsString()}\n${details.stack}',
        );
      };
      ErrorWidget.builder = (details) => Material(
        color: Colors.white,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Widget error:\n${details.exceptionAsString()}\n\n${details.stack}',
            style: TextStyle(color: Colors.red, fontSize: AppTextSize.caption),
          ),
        ),
      );

      try {
        debugPrint('[init] SharedPreferences...');
        await sharedPrefs.sharePrefsInit();
        sharedPrefs.initSettings();
        debugPrint('[init] Database...');
        await DB.init();
        debugPrint('[init] Categories...');
        await categoryRepository.init();
        sharedPrefs.getCurrency();
        debugPrint('[init] Exchange rates...');
        await ExchangeRateService.instance.init();
        unawaited(ExchangeRateService.instance.maybeRefreshOnStart());
        debugPrint('[init] Notifications...');
        NotificationService.onRecurringNotificationTap = () {
          rootNavigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => const RecurringTransactionsPage(),
            ),
          );
        };
        await NotificationService.instance.init();
        await RecurringTransactionService.instance.refreshDueOccurrences();
        await RecurringTransactionService.instance.refreshNotifications();
        await NotificationService.instance.scheduleDailyReminder();
        debugPrint('[init] Firebase...');
        await FirebaseBootstrap.initialize();
        debugPrint('[init] done');
      } catch (e, st) {
        // Tampilkan error di layar (bukan white screen) agar mudah di-debug.
        debugPrint('[init] FAILED: $e\n$st');
        runApp(
          MaterialApp(
            home: Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Init error:\n$e\n\n$st',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: AppTextSize.caption,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        return;
      }

      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => OnCurrencySelected()),
            ChangeNotifierProvider(create: (_) => InputModelList()),
          ],
          child: const MyApp(),
        ),
      );
    },
    (error, stack) {
      debugPrint('[zone] Uncaught: $error\n$stack');
    },
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  static void setLocale(BuildContext context, Locale newLocale) {
    final state = context.findAncestorStateOfType<_MyAppState>();
    state?.setLocale(newLocale);
  }

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale? _locale;

  void setLocale(Locale locale) {
    if (_locale == locale) return;

    setState(() {
      _locale = locale;
    });
  }

  @override
  void initState() {
    super.initState();
    SharedPrefs.onLocaleChanged = _applyLocale;
  }

  @override
  void dispose() {
    SharedPrefs.onLocaleChanged = null;
    super.dispose();
  }

  void _applyLocale(Locale locale) {
    if (mounted) {
      setLocale(locale);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _locale ??= sharedPrefs.getLocale();
  }

  @override
  Widget build(BuildContext context) {
    if (_locale == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: Colors.blue.shade800),
          ),
        ),
      );
    }

    return ScreenUtilInit(
      designSize: const Size(428, 926),
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: rootNavigatorKey,
          title: 'Mizanaa',
          debugShowCheckedModeBanner: false,
          builder: (context, child) => AppLock(
            initiallyEnabled:
                sharedPrefs.isPasscodeOn &&
                sharedPrefs.passcodeScreenLock.isNotEmpty,
            initialBackgroundLockLatency: Duration.zero,
            lockScreenBuilder: (_) => const MainLockScreen(),
            builder: (context, launchArg) => child ?? const SizedBox.shrink(),
          ),
          theme: ThemeData(
            visualDensity: VisualDensity.compact,
            textTheme: TextTheme(
              headlineSmall: TextStyle(
                fontFamily: 'OpenSans',
                fontSize: AppTextSize.hero,
                color: Colors.deepOrangeAccent,
              ),
              labelLarge: TextStyle(fontFamily: 'OpenSans'),
              titleSmall: TextStyle(fontFamily: 'NotoSans'),
              bodyMedium: TextStyle(fontFamily: 'NotoSans'),
            ),
            colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.indigo)
                .copyWith(secondary: Colors.orange),
            textSelectionTheme: const TextSelectionThemeData(
              cursorColor: Colors.amberAccent,
            ),
          ),
          home: const AuthGate(),
          locale: _locale,
          localizationsDelegates: const [
            AppLocalization.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en', 'US'),
            Locale('id', 'ID'),
            Locale('ar', 'SA'),
          ],
          localeResolutionCallback: (locale, supportedLocales) {
            if (locale == null) {
              return supportedLocales.first;
            }

            for (final supportedLocale in supportedLocales) {
              if (supportedLocale.languageCode == locale.languageCode &&
                  supportedLocale.countryCode == locale.countryCode) {
                return supportedLocale;
              }
            }

            for (final supportedLocale in supportedLocales) {
              if (supportedLocale.languageCode == locale.languageCode) {
                return supportedLocale;
              }
            }

            return supportedLocales.first;
          },
        );
      },
    );
  }
}
