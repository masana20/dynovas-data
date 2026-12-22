import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../models/app_notification.dart';
import '../services/push_notification_service.dart';

class NotificationsState {
  const NotificationsState({
    required this.items,
    required this.initialized,
    required this.osPushReady,
    this.fcmReady = false,
    this.fcmToken,
  });

  final List<AppNotification> items;
  final bool initialized;
  final bool osPushReady;
  final bool fcmReady;
  final String? fcmToken;

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    List<AppNotification>? items,
    bool? initialized,
    bool? osPushReady,
    bool? fcmReady,
    String? fcmToken,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      initialized: initialized ?? this.initialized,
      osPushReady: osPushReady ?? this.osPushReady,
      fcmReady: fcmReady ?? this.fcmReady,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier(this._service, this._router)
    : super(
        NotificationsState(
          items: _initialNotifications(),
          initialized: false,
          osPushReady: false,
        ),
      );

  final PushNotificationService _service;
  final GoRouter _router;
  int _pushIdSeq = 1000;

  static List<AppNotification> _initialNotifications() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'notif_001',
        title: 'MTN 2 GB SME Data Delivered',
        body:
            'Your MTN 2 GB SME data order for 0803 123 4567 succeeded. Tap to view receipt.',
        category: NotificationCategory.data,
        target: const NotificationRouteTarget(
          route: '/transactions',
          transactionId: 'tx_001',
        ),
        timestamp: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: 'notif_002',
        title: 'Save on MTN & Airtel SME Bundles',
        body:
            'Get instant 30-day data bundles from ₦165 directly from your wallet. Tap to buy data.',
        category: NotificationCategory.promo,
        target: const NotificationRouteTarget(route: '/buy-data'),
        timestamp: now.subtract(const Duration(hours: 6)),
      ),
      AppNotification(
        id: 'notif_003',
        title: 'Wallet Credited (₦15,000)',
        body:
            'Your Moniepoint MFB automated transfer has been credited. Tap to open Fund Wallet.',
        category: NotificationCategory.wallet,
        target: const NotificationRouteTarget(route: '/fund-wallet'),
        timestamp: now.subtract(const Duration(days: 1, hours: 3)),
        isRead: true,
      ),
      AppNotification(
        id: 'notif_004',
        title: 'Enable Fingerprint / Face ID for Purchases',
        body:
            'Authorize data, airtime, and bill payments faster using biometrics in Settings → Security.',
        category: NotificationCategory.security,
        target: const NotificationRouteTarget(route: '/settings/security'),
        timestamp: now.subtract(const Duration(days: 2)),
        isRead: true,
      ),
    ];
  }

  Future<void> initialize() async {
    if (state.initialized) return;
    final result = await _service.initialize(
      onNotificationTap: handleRawPayloadTap,
      onForegroundRemoteMessage: (event) {
        sendPushAndRecord(
          title: event.title,
          body: event.body,
          category: event.category,
          target: event.target,
        );
      },
      onFcmTokenUpdated: (token) {
        if (!mounted) return;
        state = state.copyWith(fcmToken: token, fcmReady: true);
      },
    );
    if (!mounted) return;
    state = state.copyWith(
      initialized: true,
      osPushReady: result.localReady,
      fcmReady: result.fcmReady,
      fcmToken: result.fcmToken ?? state.fcmToken,
    );
  }

  /// Navigates cleanly to any validated [NotificationRouteTarget].
  void navigateToTarget(NotificationRouteTarget target) {
    final uri = target.toUriString();
    if (target.isShellTab) {
      _router.go(uri);
    } else {
      _router.push(uri);
    }
  }

  /// Called when the user taps an OS push notification banner (foreground,
  /// background, or cold start) or a remote FCM/APNs data payload.
  void handleRawPayloadTap(String? rawPayload) {
    final target = NotificationRouteTarget.fromPayload(rawPayload);
    if (target == null) return;
    navigateToTarget(target);
  }

  /// Records the notification inside the in-app inbox AND triggers a real
  /// native Android/iOS push banner with the deep-link route payload.
  Future<AppNotification> sendPushAndRecord({
    required String title,
    required String body,
    required NotificationCategory category,
    required NotificationRouteTarget target,
  }) async {
    _pushIdSeq += 1;
    final item = AppNotification(
      id: 'notif_$_pushIdSeq',
      title: title,
      body: body,
      category: category,
      target: target,
      timestamp: DateTime.now(),
      isRead: false,
    );

    state = state.copyWith(items: [item, ...state.items]);

    await _service.showLocalPush(
      id: _pushIdSeq,
      title: title,
      body: body,
      target: target,
    );

    return item;
  }

  void openNotification(AppNotification item) {
    markRead(item.id);
    navigateToTarget(item.target);
  }

  void markRead(String id) {
    state = state.copyWith(
      items: state.items
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList(),
    );
  }

  void markAllRead() {
    state = state.copyWith(
      items: state.items.map((n) => n.copyWith(isRead: true)).toList(),
    );
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>(
  (ref) => PushNotificationService(),
);

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
      return NotificationsNotifier(
        ref.read(pushNotificationServiceProvider),
        ref.read(appRouterProvider),
      );
    });
