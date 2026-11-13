import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_strings.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/language_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/ride_provider.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/home/payment_success_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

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

  // Initialize Notification Engine asynchronously without blocking UI
  NotificationService.instance.initialize();

  // Run the app IMMEDIATELY - Instant render with NO black screen!
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => RideProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: const NammaTaxiApp(),
    ),
  );
}

class NammaTaxiApp extends StatelessWidget {
  const NammaTaxiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppStrings.appName,
      theme: AppTheme.lightTheme,
      locale: langProvider.currentLocale,
      home: const PaymentSuccessScreen(),
    );
  }
}
