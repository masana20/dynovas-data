import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/app_notification.dart';

/// Top-level FCM background isolate handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> dynovasFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint('FCM background init skipped: $e');
  }
}

class PushInitResult {
  const PushInitResult({
    required this.localReady,
    required this.fcmReady,
    this.fcmToken,
  });

  final bool localReady;
  final bool fcmReady;
  final String? fcmToken;
}

class RemotePushEvent {
  const RemotePushEvent({
    required this.title,
    required this.body,
    required this.category,
    required this.target,
  });

  final String title;
  final String body;
  final NotificationCategory category;
  final NotificationRouteTarget target;
}

/// Unified native + Firebase Cloud Messaging (FCM) push notification service.
///
/// - Displays real native Android & iOS push notifications (`flutter_local_notifications`)
/// - Connects to Firebase Cloud Messaging (`firebase_core` + `firebase_messaging`)
///   for foreground (`onMessage`), background tap (`onMessageOpenedApp`),
///   and killed-state launch (`getInitialMessage`) deep-link routing.
/// - Degrades gracefully if running in unit tests or without Firebase config.
class PushNotificationService {
  PushNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  static const String _androidChannelId = 'dynovas_alerts_v1';
  static const String _androidChannelName = 'Dynovas Data Alerts';
  static const String _androidChannelDesc =
      'Transaction updates, wallet credits, and service offers from Dynovas Data.';

  static NotificationCategory parseCategory(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final c in NotificationCategory.values) {
      if (c.name == normalized) return c;
    }
    return NotificationCategory.promo;
  }

  Future<PushInitResult> initialize({
    required void Function(String? payload) onNotificationTap,
    void Function(RemotePushEvent event)? onForegroundRemoteMessage,
    void Function(String token)? onFcmTokenUpdated,
  }) async {
    if (_initialized) {
      return const PushInitResult(localReady: true, fcmReady: false);
    }

    var localReady = false;
    var fcmReady = false;
    String? fcmToken;

    // 1. Initialize native local notifications (Android channel + iOS permissions)
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _plugin
          .initialize(
            settings,
            onDidReceiveNotificationResponse: (response) {
              onNotificationTap(response.payload);
            },
          )
          .timeout(const Duration(seconds: 2), onTimeout: () => false);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _androidChannelId,
            _androidChannelName,
            description: _androidChannelDesc,
            importance: Importance.high,
          ),
        );
        await androidPlugin.requestNotificationsPermission().timeout(
          const Duration(seconds: 2),
          onTimeout: () => false,
        );
      }

      final launchDetails = await _plugin
          .getNotificationAppLaunchDetails()
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationTap(payload);
        }
      }
      localReady = true;
    } on MissingPluginException {
      localReady = false;
    } on PlatformException {
      localReady = false;
    } catch (e) {
      debugPrint('Local notification init skipped: $e');
    }

    // 2. Initialize Firebase Core + Firebase Cloud Messaging (remote push)
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp().timeout(const Duration(seconds: 4));
      }

      FirebaseMessaging.onBackgroundMessage(dynovasFirebaseBackgroundHandler);

      final messaging = FirebaseMessaging.instance;

      // Capture background/cold-start notification taps IMMEDIATELY (before
      // permission/APNs/token calls) so post-login deep-link routing is never missed.
      _onOpenedAppSub?.cancel();
      _onOpenedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final target = NotificationRouteTarget.fromMap(message.data);
        onNotificationTap(target.toPayloadJson());
      });

      final initialMessage = await messaging.getInitialMessage().timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );
      if (initialMessage != null) {
        final target = NotificationRouteTarget.fromMap(initialMessage.data);
        onNotificationTap(target.toPayloadJson());
      }

      await messaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
            provisional: false,
          )
          .timeout(const Duration(seconds: 4));

      await messaging
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          )
          .timeout(const Duration(seconds: 2));

      // On iOS, wait briefly for Apple APNs registration before requesting the FCM token
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        for (var attempt = 0; attempt < 5; attempt++) {
          final apnsToken = await messaging.getAPNSToken().timeout(
            const Duration(seconds: 2),
            onTimeout: () => null,
          );
          if (apnsToken != null && apnsToken.isNotEmpty) {
            break;
          }
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }

      fcmToken = await messaging.getToken().timeout(
        const Duration(seconds: 4),
        onTimeout: () => null,
      );
      if (fcmToken != null && fcmToken.isNotEmpty) {
        onFcmTokenUpdated?.call(fcmToken);
      }

      _onTokenRefreshSub?.cancel();
      _onTokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty) {
          onFcmTokenUpdated?.call(newToken);
        }
      });

      // Foreground FCM message -> show native OS banner + record into inbox
      _onMessageSub?.cancel();
      _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
        final title =
            message.notification?.title ??
            message.data['title']?.toString() ??
            'Dynovas Data';
        final body =
            message.notification?.body ??
            message.data['body']?.toString() ??
            'Tap to open Dynovas Data.';
        final target = NotificationRouteTarget.fromMap(message.data);
        final category = parseCategory(message.data['category']?.toString());

        onForegroundRemoteMessage?.call(
          RemotePushEvent(
            title: title,
            body: body,
            category: category,
            target: target,
          ),
        );
      });

      fcmReady = true;
    } on MissingPluginException {
      fcmReady = false;
    } on PlatformException {
      fcmReady = false;
    } catch (e) {
      debugPrint('Firebase Messaging init skipped: $e');
      fcmReady = false;
    }

    _initialized = localReady || fcmReady;
    return PushInitResult(
      localReady: localReady,
      fcmReady: fcmReady,
      fcmToken: fcmToken,
    );
  }

  Future<bool> showLocalPush({
    required int id,
    required String title,
    required String body,
    required NotificationRouteTarget target,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        _androidChannelId,
        _androidChannelName,
        channelDescription: _androidChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin
          .show(id, title, body, details, payload: target.toPayloadJson())
          .timeout(const Duration(seconds: 2));
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Drop-in adapter for FCM / APNs foreground payloads (`message.data`).
  Future<bool> showRemotePayload({
    required int id,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) {
    final target = NotificationRouteTarget.fromMap(data);
    return showLocalPush(id: id, title: title, body: body, target: target);
  }

  void dispose() {
    _onMessageSub?.cancel();
    _onOpenedAppSub?.cancel();
    _onTokenRefreshSub?.cancel();
  }
}
