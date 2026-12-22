import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/app_notification.dart';

/// Native push notification wrapper powered by `flutter_local_notifications`.
///
/// Works immediately offline on Android & iOS (real OS banners, sound, badges,
/// and tap-to-route payloads) and exposes [showRemotePayload] as a drop-in hook
/// for Firebase Cloud Messaging (`FirebaseMessaging.onMessage` /
/// `onMessageOpenedApp`) once backend push credentials are connected.
class PushNotificationService {
  PushNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const String _androidChannelId = 'dynovas_alerts_v1';
  static const String _androidChannelName = 'Dynovas Data Alerts';
  static const String _androidChannelDesc =
      'Transaction updates, wallet credits, and service offers from Dynovas Data.';

  Future<bool> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    if (_initialized) return true;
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

      // Android 13+ notification channel & runtime permission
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

      // Check cold-start launch payload (user tapped notification while app was killed)
      final launchDetails = await _plugin
          .getNotificationAppLaunchDetails()
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationTap(payload);
        }
      }

      _initialized = true;
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (e) {
      debugPrint('PushNotificationService init skipped: $e');
      return false;
    }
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
}
