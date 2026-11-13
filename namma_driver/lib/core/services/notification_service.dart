import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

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

      try {
        await FirebaseMessaging.instance.subscribeToTopic('all_devices');
        await FirebaseMessaging.instance.subscribeToTopic('driver_app');
      } catch (_) {}

      _fcmToken = await FirebaseMessaging.instance.getToken();
      developer.log(
        '🔑 [DRIVER FCM DEVICE TOKEN]: $_fcmToken',
        name: 'NotificationService',
      );
      if (_fcmToken != null) {
        _registerDeviceTokenWithBackend(_fcmToken!, 'driver');
      }

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          showPushBanner(
            title: notification.title ?? 'NAMMA CM TAXI - Driver',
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

    // Always start real-time broadcast sync engine for drivers with internet on!
    startBroadcastSyncEngine(appType: 'driver');
  }

  Timer? _broadcastSyncTimer;
  int _lastSeenBroadcastId = 0;

  /// Start background broadcast sync engine (Runs whenever driver phone has internet on)
  void startBroadcastSyncEngine({required String appType}) {
    _broadcastSyncTimer?.cancel();
    _broadcastSyncTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      _pollActiveBroadcasts(appType);
    });
    // Initial fetch
    _pollActiveBroadcasts(appType);
  }

  Future<void> _pollActiveBroadcasts(String appType) async {
    try {
      if (_lastSeenBroadcastId == 0) {
        final prefs = await SharedPreferences.getInstance();
        _lastSeenBroadcastId = prefs.getInt('last_seen_broadcast_id_$appType') ?? 0;
      }

      final candidateUrls = ApiConstants.candidateUrls;
      if (candidateUrls.isEmpty) return;

      final baseUrl = candidateUrls.first.replaceAll(RegExp(r'/+$'), '');
      final url = Uri.parse(
        '$baseUrl/notifications/active?app_type=$appType&after_id=$_lastSeenBroadcastId',
      );

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(url);
      final res = await req.close();

      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final json = jsonDecode(body);
        if (json is Map && json['data'] is List) {
          final list = List<Map<String, dynamic>>.from(
            (json['data'] as List).whereType<Map<String, dynamic>>(),
          );
          list.sort((a, b) => ((a['id'] ?? 0) as int).compareTo((b['id'] ?? 0) as int));

          for (final item in list) {
            final id = (item['id'] ?? 0) as int;
            if (id > _lastSeenBroadcastId) {
              _lastSeenBroadcastId = id;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setInt('last_seen_broadcast_id_$appType', id);

              final title = (item['title'] ?? 'NAMMA CM TAXI').toString();
              final message = (item['message'] ?? '').toString();

              await showPushBanner(
                id: id,
                title: title,
                body: message,
                payload: 'BROADCAST:$id',
              );
            }
          }
        }
      }
      client.close();
    } catch (_) {
      // Offline fallback: silence network error
    }
  }

  Future<void> _registerDeviceTokenWithBackend(String token, String appType) async {
    try {
      final candidateUrls = ApiConstants.candidateUrls;
      if (candidateUrls.isEmpty) return;

      final baseUrl = candidateUrls.first.replaceAll(RegExp(r'/+$'), '');
      final url = Uri.parse('$baseUrl/notifications/register-token');
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final req = await client.postUrl(url);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'fcm_token': token,
        'app_type': appType,
        'platform': Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'other'),
      }));
      await req.close();
      client.close();
    } catch (_) {}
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

