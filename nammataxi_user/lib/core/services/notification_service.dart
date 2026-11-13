import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

/// Top-level background message handler required by Firebase Messaging
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
  developer.log(
    'FCM Background message received: ${message.messageId}',
    name: 'NotificationService',
  );
}

/// Top-level background notification action handler (e.g. Copy OTP tapped from lockscreen/background)
@pragma('vm:entry-point')
void _notificationTapBackground(NotificationResponse response) {
  if (response.payload != null && response.payload!.startsWith('OTP:')) {
    final otp = response.payload!.replaceFirst('OTP:', '').trim();
    Clipboard.setData(ClipboardData(text: otp));
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  bool _isFirebaseInitialized = false;

  /// Global notifier when an OTP is copied from notification action
  final ValueNotifier<String?> latestCopiedOtp = ValueNotifier<String?>(null);

  String? get fcmToken => _fcmToken;
  bool get isFirebaseInitialized => _isFirebaseInitialized;

  // Channel details for Android Heads-up Push Notifications
  static const String _channelId = 'namma_taxi_otp_channel';
  static const String _channelName = 'Namma Taxi OTP & Security Alerts';
  static const String _channelDesc =
      'Instant notification channel for login verification OTP and alerts';

  /// Initialize Local Notification Engine immediately without blocking UI
  Future<void> initialize() async {
    try {
      // 1. Initialize Local Notifications Plugin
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
          handleNotificationResponse(response);
        },
        onDidReceiveBackgroundNotificationResponse: _notificationTapBackground,
      );

      // 2. Create High-Priority Notification Channel for Android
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
      }
    } catch (e) {
      developer.log('Local notifications initialization note: $e', name: 'NotificationService');
    }

    // 3. Initialize Firebase & Permissions asynchronously in background
    // (Never blocks Flutter UI rendering so NO black screen!)
    Future.delayed(const Duration(milliseconds: 500), () {
      _initFirebaseAndPermissions();
    });
  }

  /// Handle Notification Taps and "Copy OTP" Action Clicks
  Future<void> handleNotificationResponse(NotificationResponse response) async {
    final payload = response.payload;
    developer.log(
      'Notification response received: actionId=${response.actionId}, payload=$payload',
      name: 'NotificationService',
    );

    if (payload != null && payload.startsWith('OTP:')) {
      final otp = payload.replaceFirst('OTP:', '').trim();
      // Copy directly to Android/iOS System Clipboard
      await Clipboard.setData(ClipboardData(text: otp));
      latestCopiedOtp.value = otp;
      developer.log('📋 OTP copied to clipboard successfully: $otp', name: 'NotificationService');
    }
  }

  /// Background initialization for Firebase & FCM
  Future<void> _initFirebaseAndPermissions() async {
    // Request permission safely after app window is open
    try {
      final AndroidFlutterLocalNotificationsPlugin? androidPlatform =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlatform?.requestNotificationsPermission();
    } catch (_) {}

    try {
      if (Firebase.apps.isEmpty) {
        try {
          await Firebase.initializeApp().timeout(const Duration(seconds: 4));
        } catch (_) {
          // Fallback with exact project options from google-services.json
          await Firebase.initializeApp(
            options: const FirebaseOptions(
              apiKey: 'AIzaSyBm6aGXKRmgEBnTQhFu0gk53OeGI-uuTQo',
              appId: '1:301582221910:android:54aa89208c877d100031f7',
              messagingSenderId: '301582221910',
              projectId: 'nama-taxi',
              storageBucket: 'nama-taxi.firebasestorage.app',
            ),
          ).timeout(const Duration(seconds: 4));
        }
      }
      _isFirebaseInitialized = true;
      developer.log('Firebase initialized successfully!', name: 'NotificationService');

      try {
        FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      } catch (_) {}

      try {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        ).timeout(const Duration(seconds: 3));
      } catch (_) {}

      try {
        await FirebaseMessaging.instance.subscribeToTopic('all_devices');
        await FirebaseMessaging.instance.subscribeToTopic('user_app');
      } catch (_) {}

      try {
        _fcmToken = await FirebaseMessaging.instance.getToken().timeout(
          const Duration(seconds: 3),
          onTimeout: () => null,
        );
        if (_fcmToken != null) {
          developer.log('🔑 [FCM DEVICE TOKEN]: $_fcmToken', name: 'NotificationService');
          _registerDeviceTokenWithBackend(_fcmToken!, 'user');
        }
      } catch (_) {}

      // Foreground message listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          showPushBanner(
            title: notification.title ?? 'NAMMA CM TAXI',
            body: notification.body ?? '',
          );
        }
      });
    } catch (e) {
      _isFirebaseInitialized = false;
      developer.log('Firebase background init note: $e', name: 'NotificationService');
    }

    // Always start real-time broadcast sync engine so every connected device receives admin pushes!
    startBroadcastSyncEngine(appType: 'user');
  }

  Timer? _broadcastSyncTimer;
  int _lastSeenBroadcastId = 0;

  /// Start background broadcast sync engine (Runs whenever device has internet on)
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

      final cleanBase = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
      final url = Uri.parse(
        '$cleanBase/notifications/active?app_type=$appType&after_id=$_lastSeenBroadcastId',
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
          // Sort oldest first so notifications appear in order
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
                summaryText: 'Broadcast Alert',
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
      final cleanBase = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
      final url = Uri.parse('$cleanBase/notifications/register-token');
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

  /// Sends a real Heads-Up Banner Push Notification with OTP and a "Copy Code" Action Button!
  Future<void> sendOtpPushNotification({
    required String otp,
    required String phone,
    String appName = 'Namma Taxi',
  }) async {
    print('🔔 [$appName] OTP for $phone : $otp');
    final title = '🚕 $appName OTP: $otp';
    final body = 'Your verification code is $otp';

    await showPushBanner(
      title: title,
      body: body,
      payload: 'OTP:$otp',
      summaryText: 'OTP',
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'copy_code',
          '📋 Copy OTP',
          showsUserInterface: true,
          cancelNotification: false,
        ),
      ],
    );
  }

  /// 1. Driver Almost Arrived Notification (within 1 km of pickup)
  Future<void> sendDriverAlmostArrivedNotification({
    required String driverName,
    required String vehicleModel,
    required String vehicleNumber,
  }) async {
    const title = '🚕 Driver Almost Arrived';
    final body = 'Driver $driverName is within 1 km. Please be ready.';

    await showPushBanner(
      id: 2001,
      title: title,
      body: body,
      summaryText: 'Driver Near',
      payload: 'DRIVER_ARRIVING',
    );
  }

  /// 2. Destination Approaching Notification (within 1 km of destination)
  Future<void> sendDestinationApproachingNotification({
    required String dropAddress,
  }) async {
    const title = '📍 Destination in 1 km';
    const body = 'Reaching destination shortly.';

    await showPushBanner(
      id: 2002,
      title: title,
      body: body,
      summaryText: 'Destination Near',
      payload: 'DESTINATION_NEAR',
    );
  }

  /// 3. Ride Completed Notification
  Future<void> sendRideCompletedNotification({
    required String dropAddress,
    required int fare,
    required String paymentMethod,
  }) async {
    const title = '🏁 Ride Completed';
    final body = 'Trip finished. Total Fare: ₹$fare.';

    await showPushBanner(
      id: 2003,
      title: title,
      body: body,
      summaryText: 'Completed',
      payload: 'RIDE_COMPLETED',
    );
  }

  /// Generic method to show an instant heads-up push notification banner
  Future<void> showPushBanner({
    required String title,
    required String body,
    String? payload,
    int id = 1001,
    String? summaryText,
    List<AndroidNotificationAction>? actions,
  }) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      actions: actions,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: summaryText ?? 'Namma CM Taxi',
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
