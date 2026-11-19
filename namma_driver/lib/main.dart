import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_strings.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/bank_provider.dart';
import 'providers/driver_duty_provider.dart';
import 'providers/earnings_provider.dart';
import 'providers/language_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/trip_provider.dart';
import 'screens/splash/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase & Push Notification Engine
  await NotificationService.instance.initialize();

  // Gracefully handle font network lookup errors when offline
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error.toString().contains('fonts.gstatic.com') ||
        error.toString().contains('google_fonts') ||
        error.toString().contains('SocketException')) {
      return true; // Handled gracefully, Flutter will use fallback system fonts
    }
    return false;
  };

  FlutterError.onError = (details) {
    if (details.exception.toString().contains('fonts.gstatic.com') ||
        details.exception.toString().contains('google_fonts') ||
        details.exception.toString().contains('SocketException')) {
      return;
    }
    FlutterError.presentError(details);
  };

  // Set system overlay styling for clean status bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => BankProvider()),
        ChangeNotifierProvider(create: (_) => DriverDutyProvider()),
        ChangeNotifierProvider(create: (_) => TripProvider()),
        ChangeNotifierProvider(create: (_) => EarningsProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: const NammaDriverApp(),
    ),
  );
}

class NammaDriverApp extends StatelessWidget {
  const NammaDriverApp({super.key});

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);

    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: AppStrings.appName,
      locale: lang.currentLocale,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
