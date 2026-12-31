import 'dart:convert';

enum NotificationCategory {
  data,
  airtime,
  cable,
  electricity,
  exam,
  wallet,
  promo,
  security,
}

/// Structured deep-link route target attached to every local/remote push
/// notification so tapping a notification navigates directly to the right screen.
class NotificationRouteTarget {
  const NotificationRouteTarget({
    required this.route,
    this.queryParams = const {},
    this.transactionId,
  });

  final String route;
  final Map<String, String> queryParams;
  final String? transactionId;

  static const Set<String> _allowedRoutes = {
    '/home',
    '/services',
    '/transactions',
    '/settings',
    '/settings/profile',
    '/settings/security',
    '/settings/statement',
    '/settings/bank',
    '/settings/referral',
    '/support',
    '/buy-data',
    '/buy-airtime',
    '/cable-tv',
    '/electricity',
    '/exam-pin',
    '/voice-bundles',
    '/verify-identity',
    '/fund-wallet',
    '/kyc-upgrade',
    '/notifications',
  };

  static const Set<String> shellTabRoutes = {
    '/home',
    '/services',
    '/transactions',
    '/settings',
  };

  bool get isShellTab => shellTabRoutes.contains(normalizedRoute);

  String get normalizedRoute {
    final lower = route.trim().toLowerCase();
    // Friendly shorthand aliases for backend / FCM payloads
    final mapped = switch (lower) {
      'data' || 'buy_data' || 'buy-data' => '/buy-data',
      'airtime' || 'buy_airtime' || 'buy-airtime' => '/buy-airtime',
      'cable' || 'cable_tv' || 'cable-tv' || 'tv' => '/cable-tv',
      'electricity' || 'nepa' || 'power' => '/electricity',
      'exam' || 'exam_pin' || 'exam-pin' || 'epin' => '/exam-pin',
      'identity' ||
      'verify_identity' ||
      'verify-identity' ||
      'nin' ||
      'bvn' => '/verify-identity',
      'wallet' || 'fund' || 'fund_wallet' || 'fund-wallet' => '/fund-wallet',
      'transaction' || 'transactions' || 'history' => '/transactions',
      'services' => '/services',
      'settings' || 'profile' => '/settings',
      'security' || 'pin' || 'biometric' => '/settings/security',
      'referral' || 'referrals' => '/settings/referral',
      'statement' => '/settings/statement',
      'bank' || 'bank_settings' => '/settings/bank',
      'support' || 'help' => '/support',
      'notifications' => '/notifications',
      'home' => '/home',
      _ => route.trim().startsWith('/') ? route.trim() : '/${route.trim()}',
    };
    return _allowedRoutes.contains(mapped) ? mapped : '/home';
  }

  /// Friendly display label shown in the Notifications inbox.
  String get destinationLabel {
    return switch (normalizedRoute) {
      '/buy-data' => 'Buy Data',
      '/buy-airtime' => 'Buy Airtime',
      '/cable-tv' =>
        queryParams['provider'] != null
            ? '${queryParams['provider']} Cable TV'
            : 'Cable TV',
      '/electricity' => 'Pay Electricity',
      '/exam-pin' => 'Exam PINs',
      '/voice-bundles' => 'Smile, Kirani & Alpha',
      '/verify-identity' => 'Verify Identity',
      '/fund-wallet' => 'Fund Wallet',
      '/kyc-upgrade' => 'Upgrade KYC',
      '/transactions' =>
        transactionId != null ? 'View Receipt' : 'Transactions',
      '/services' => 'Services',
      '/settings/security' => 'Security',
      '/settings/referral' => 'Referral',
      '/settings/statement' => 'Statement',
      '/settings/bank' => 'Bank Settings',
      '/support' => 'Customer Support',
      _ => 'Home',
    };
  }

  String toUriString() {
    final params = <String, String>{...queryParams};
    if (transactionId != null && transactionId!.isNotEmpty) {
      params['txId'] = transactionId!;
    }
    if (params.isEmpty) return normalizedRoute;
    return Uri(path: normalizedRoute, queryParameters: params).toString();
  }

  String toPayloadJson() {
    return jsonEncode({
      'route': normalizedRoute,
      if (queryParams.isNotEmpty) 'params': queryParams,
      if (transactionId != null) 'txId': transactionId,
    });
  }

  static NotificationRouteTarget? fromPayload(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();

    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          return fromMap(decoded);
        }
      } catch (_) {
        // Fall through to plain route parsing
      }
    }

    // Parse raw URI or shorthand string (e.g. "/cable-tv?provider=DStv" or "data")
    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final qp = Map<String, String>.from(uri.queryParameters);
      final txId = qp.remove('txId') ?? qp.remove('transaction_id');
      return NotificationRouteTarget(
        route: uri.path.isEmpty ? trimmed : uri.path,
        queryParams: qp,
        transactionId: txId,
      );
    }

    return NotificationRouteTarget(route: trimmed);
  }

  /// Parses an incoming remote FCM/APNs `data` map into a safe route target.
  static NotificationRouteTarget fromMap(Map<String, dynamic> map) {
    final routeRaw = (map['route'] ?? map['screen'] ?? map['type'] ?? '/home')
        .toString();
    final txId = (map['txId'] ?? map['transaction_id'] ?? map['tx_id'])
        ?.toString();
    final params = <String, String>{};
    if (map['params'] is Map) {
      (map['params'] as Map).forEach((k, v) {
        if (k != null && v != null) {
          params[k.toString()] = v.toString();
        }
      });
    }
    if (map['provider'] != null) {
      params['provider'] = map['provider'].toString();
    }
    return NotificationRouteTarget(
      route: routeRaw,
      queryParams: params,
      transactionId: (txId != null && txId.isNotEmpty) ? txId : null,
    );
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.target,
    required this.timestamp,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final NotificationRouteTarget target;
  final DateTime timestamp;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      category: category,
      target: target,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}
