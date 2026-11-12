import 'dart:async';
import 'dart:developer' as developer;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  developer.log(
    'FCM Background message received: ${message.messageId}',
    name: 'NotificationService',
  );
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  bool _isFirebaseInitialized = false;

  String? get fcmToken => _fcmToken;
  bool get isFirebaseInitialized => _isFirebaseInitialized;

  static const String _channelId = 'namma_driver_otp_channel';
  static const String _channelName = 'Namma Driver OTP & Duty Alerts';
  static const String _channelDesc =
      'Instant notification channel for driver login verification and ride dispatch';

  Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        developer.log(
          'Driver notification tapped: ${response.payload}',
          name: 'NotificationService',
        );
      },
    );

    final AndroidFlutterLocalNotificationsPlugin? androidPlatform =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlatform != null) {
      await androidPlatform.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: true,
        ),
      );

      await androidPlatform.requestNotificationsPermission();
    }

    try {
      await Firebase.initializeApp();
      _isFirebaseInitialized = true;
      developer.log('Firebase Driver initialized successfully!', name: 'NotificationService');

      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      developer.log(
        'FCM Driver Authorization status: ${settings.authorizationStatus}',
        name: 'NotificationService',
      );

      _fcmToken = await FirebaseMessaging.instance.getToken();
      developer.log(
        '🔑 [DRIVER FCM DEVICE TOKEN]: $_fcmToken',
        name: 'NotificationService',
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          showPushBanner(
            title: notification.title ?? 'Namma Driver',
            body: notification.body ?? '',
          );
        }
      });
    } catch (e) {
      _isFirebaseInitialized = false;
      developer.log(
        '⚠️ Firebase not yet configured or google-services.json not found: $e',
        name: 'NotificationService',
      );
      developer.log(
        'ℹ️ Using built-in Push Notification engine for instant OTP delivery.',
        name: 'NotificationService',
      );
    }
  }

  Future<void> sendOtpPushNotification({
    required String otp,
    required String phone,
    String appName = 'Namma Driver',
  }) async {
    final title = '🚕 $appName Verification Code';
    final body =
        'Your Driver login OTP is $otp. Use this code to verify your phone number ($phone). Do not share this OTP.';

    await showPushBanner(
      title: title,
      body: body,
      payload: 'OTP:$otp',
    );
  }

  Future<void> showPushBanner({
    required String title,
    required String body,
    String? payload,
    int id = 2001,
  }) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'Verification Code',
      ),
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      id,
      title,
      body,
      platformDetails,
      payload: payload,
    );
  }
}

