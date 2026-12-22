import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../models/app_notification.dart';
import '../providers/notifications_provider.dart';

class _TestPushPreset {
  const _TestPushPreset({
    required this.label,
    required this.title,
    required this.body,
    required this.category,
    required this.target,
  });

  final String label;
  final String title;
  final String body;
  final NotificationCategory category;
  final NotificationRouteTarget target;
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _unreadOnly = false;

  static const List<_TestPushPreset> _presets = [
    _TestPushPreset(
      label: 'Buy Data Promo → /buy-data',
      title: 'Flash Data Deal Available',
      body: 'MTN 1 GB SME Data is live at ₦295. Tap to open Buy Data.',
      category: NotificationCategory.data,
      target: NotificationRouteTarget(route: '/buy-data'),
    ),
    _TestPushPreset(
      label: 'Transaction Receipt → /transactions',
      title: 'Transaction Receipt Ready',
      body: 'MTN 2 GB SME Data (₦580) succeeded. Tap to inspect receipt.',
      category: NotificationCategory.data,
      target: NotificationRouteTarget(
        route: '/transactions',
        transactionId: 'tx_001',
      ),
    ),
    _TestPushPreset(
      label: 'DStv Cable Reminder → /cable-tv?provider=DStv',
      title: 'Renew Your DStv Subscription',
      body:
          'Avoid interruptions — renew DStv in seconds. Tap to open Cable TV.',
      category: NotificationCategory.cable,
      target: NotificationRouteTarget(
        route: '/cable-tv',
        queryParams: {'provider': 'DStv'},
      ),
    ),
    _TestPushPreset(
      label: 'NEPA Token Alert → /electricity',
      title: 'Instant NEPA Electricity Tokens',
      body: 'Prepaid & Postpaid bills across all 11 DisCos. Tap to pay now.',
      category: NotificationCategory.electricity,
      target: NotificationRouteTarget(route: '/electricity'),
    ),
    _TestPushPreset(
      label: 'Wallet Funding → /fund-wallet',
      title: 'Fund Wallet Instantly',
      body:
          'Use your dedicated Moniepoint or Wema account. Tap to view details.',
      category: NotificationCategory.wallet,
      target: NotificationRouteTarget(route: '/fund-wallet'),
    ),
    _TestPushPreset(
      label: 'Exam PINs → /exam-pin',
      title: 'WAEC & JAMB PINs In Stock',
      body: 'Buy WAEC, NECO, NABTEB & JAMB e-PINs instantly.',
      category: NotificationCategory.exam,
      target: NotificationRouteTarget(route: '/exam-pin'),
    ),
    _TestPushPreset(
      label: 'Referral Bonus → /settings/referral',
      title: 'Refer a Friend & Earn',
      body: 'Share your Dynovas referral code to earn rewards.',
      category: NotificationCategory.promo,
      target: NotificationRouteTarget(route: '/settings/referral'),
    ),
  ];

  void _showTestPushSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Send Test Push Notification',
                    style: AppTextStyles.headlineSmall(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Triggers a native OS push banner with a deep-link route — tap it to jump straight to that screen.',
                    style: AppTextStyles.bodySmall(context),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _presets.length,
                      separatorBuilder: (_, _) =>
                          const Divider(color: AppColors.hairlineBorder),
                      itemBuilder: (ctx, idx) {
                        final p = _presets[idx];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: _CategoryCircle(category: p.category),
                          title: Text(
                            p.title,
                            style: AppTextStyles.titleSmall(context),
                          ),
                          subtitle: Text(
                            p.label,
                            style: AppTextStyles.labelSmall(context),
                          ),
                          trailing: const Icon(
                            Icons.send_rounded,
                            size: 18,
                            color: AppColors.ctaCopper,
                          ),
                          onTap: () async {
                            Navigator.of(sheetCtx).pop();
                            await ref
                                .read(notificationsProvider.notifier)
                                .sendPushAndRecord(
                                  title: p.title,
                                  body: p.body,
                                  category: p.category,
                                  target: p.target,
                                  triggerRemoteBackendTest: true,
                                );
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Push sent → routes to ${p.target.destinationLabel}',
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final items = _unreadOnly
        ? state.items.where((n) => !n.isRead).toList()
        : state.items;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            key: const Key('test_push_btn'),
            tooltip: 'Test Push Route',
            onPressed: _showTestPushSheet,
            icon: const Icon(
              Icons.notification_add_outlined,
              color: AppColors.ctaCopper,
            ),
          ),
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(notificationsProvider.notifier).markAllRead(),
              child: Text(
                'Mark all',
                style: AppTextStyles.labelMedium(
                  context,
                  color: AppColors.ctaCopper,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Clean Filter Bar (All / Unread / FCM Token)
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.rs(16),
                context.rs(6),
                context.rs(16),
                context.rs(10),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _FilterPill(
                      label: 'All (${state.items.length})',
                      active: !_unreadOnly,
                      onTap: () => setState(() => _unreadOnly = false),
                    ),
                    _FilterPill(
                      label: 'Unread (${state.unreadCount})',
                      active: _unreadOnly,
                      onTap: () => setState(() => _unreadOnly = true),
                    ),
                    if (state.fcmToken != null && state.fcmToken!.isNotEmpty)
                      InkWell(
                        key: const Key('copy_fcm_token_btn'),
                        borderRadius: BorderRadius.circular(99),
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: state.fcmToken!),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Device FCM token copied.'),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softCopperTint,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_done_outlined,
                                size: 13,
                                color: AppColors.ctaCopper,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'FCM Token',
                                style: AppTextStyles.labelSmall(
                                  context,
                                  color: AppColors.ctaCopper,
                                ).copyWith(fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.hairlineBorder),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(context.rs(32)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              size: 44,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _unreadOnly
                                  ? 'All caught up — no unread notifications.'
                                  : 'No notifications yet.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium(context),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        context.rs(16),
                        context.rs(6),
                        context.rs(16),
                        context.rs(24),
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const Divider(color: AppColors.hairlineBorder),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return InkWell(
                          key: Key('notif_item_${item.id}'),
                          onTap: () => ref
                              .read(notificationsProvider.notifier)
                              .openNotification(item),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: context.rs(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _CategoryCircle(category: item.category),
                                SizedBox(width: context.rs(12)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  AppTextStyles.titleSmall(
                                                    context,
                                                  ).copyWith(
                                                    fontWeight: item.isRead
                                                        ? FontWeight.w500
                                                        : FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          if (!item.isRead) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: AppColors.ctaCopper,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.body,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.bodySmall(context),
                                      ),
                                      const SizedBox(height: 7),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              DynovasFormatters.shortDate(
                                                item.timestamp,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.labelSmall(
                                                context,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    item
                                                        .target
                                                        .destinationLabel,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style:
                                                        AppTextStyles.labelSmall(
                                                          context,
                                                          color: AppColors
                                                              .ctaCopper,
                                                        ).copyWith(
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 15,
                                                  color: AppColors.ctaCopper,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.ctaCopper : AppColors.warmCream,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall(
            context,
            color: active ? AppColors.pureWhite : AppColors.textPrimary,
          ).copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _CategoryCircle extends StatelessWidget {
  const _CategoryCircle({required this.category});

  final NotificationCategory category;

  IconData _icon() {
    switch (category) {
      case NotificationCategory.data:
        return Icons.wifi_rounded;
      case NotificationCategory.airtime:
        return Icons.phone_android_outlined;
      case NotificationCategory.cable:
        return Icons.live_tv_outlined;
      case NotificationCategory.electricity:
        return Icons.bolt_outlined;
      case NotificationCategory.exam:
        return Icons.school_outlined;
      case NotificationCategory.wallet:
        return Icons.account_balance_wallet_outlined;
      case NotificationCategory.promo:
        return Icons.local_offer_outlined;
      case NotificationCategory.security:
        return Icons.shield_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        color: AppColors.softCopperTint,
        shape: BoxShape.circle,
      ),
      child: Icon(_icon(), size: 20, color: AppColors.richMahogany),
    );
  }
}
