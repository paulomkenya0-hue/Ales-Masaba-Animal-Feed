import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/strings_sw.dart';
import 'core/services/firebase_service.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/product_provider.dart';
import 'presentation/providers/sales_provider.dart';
import 'presentation/providers/dashboard_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/customer_provider.dart';
import 'presentation/screens/splash/splash_screen.dart';

void main() {
  late final Zone appZone;
  runZonedGuarded(() async {
    appZone = Zone.current;
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (details) {
      Zone.current.handleUncaughtError(details.exception, details.stack ?? StackTrace.empty);
    };
    await initializeDateFormatting('sw');

    // Firebase (Auth + Firestore). Ikiwa haipo mtandao wakati wa kuanza,
    // Firestore itaendelea kufanya kazi kwa kutumia cache ya ndani baada ya
    // muunganisho wa kwanza kufanikiwa angalau mara moja.
    try {
      await FirebaseService.initialize();
    } catch (e) {
      if (kIsWeb) rethrow;
      debugPrint('Firebase init error (itaendelea Offline): $e');
    }

    runApp(const AlesMasabaApp());
  }, (error, stackTrace) {
    appZone.run(() => runApp(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Text(
                'CRASH ERROR:\n\n$error\n\n$stackTrace',
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
            ),
          ),
        ),
      ),
    )));
  });
}

class AlesMasabaApp extends StatelessWidget {
  const AlesMasabaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => SalesProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => CustomerProvider()),
      ],
      child: MaterialApp(
        title: SW.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        locale: const Locale('sw'),
        supportedLocales: const [Locale('sw'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const SplashScreen(),
      ),
    );
  }
}
