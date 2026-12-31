import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/providers/auth_provider.dart';

class _InvitedFriend {
  const _InvitedFriend({
    required this.fullName,
    required this.username,
    required this.joinedAt,
  });

  final String fullName;
  final String username;
  final DateTime? joinedAt;
}

class ReferralScreen extends ConsumerStatefulWidget {
  const ReferralScreen({super.key});

  @override
  ConsumerState<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends ConsumerState<ReferralScreen> {
  String? _liveCode;
  int _totalReferrals = 0;
  int _totalBonusNgn = 0;
  List<_InvitedFriend> _friends = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadReferrals();
  }

  Future<void> _loadReferrals() async {
    final api = ref.read(apiClientProvider);
    if (api.useMockMode) return;
    setState(() => _loading = true);
    try {
      final res = await api.get('/referrals');
      final data = res['data'];
      if (data is Map<String, dynamic> && mounted) {
        final rawList = data['referrals'];
        final parsed = <_InvitedFriend>[];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              parsed.add(
                _InvitedFriend(
                  fullName: (item['fullName'] ?? 'User').toString(),
                  username: (item['username'] ?? '').toString(),
                  joinedAt: DateTime.tryParse(
                    (item['joinedAt'] ?? '').toString(),
                  ),
                ),
              );
            }
          }
        }
        setState(() {
          final rc = data['referralCode']?.toString().trim();
          if (rc != null && rc.isNotEmpty) _liveCode = rc;
          _totalReferrals =
              (data['totalReferrals'] as num?)?.toInt() ?? parsed.length;
          _totalBonusNgn = (data['totalBonusNgn'] as num?)?.round() ?? 0;
          _friends = parsed;
        });
      }
    } catch (_) {
      // Keep cached user referralCode cleanly if offline
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _referralCodeFor(String? username) {
    final cleaned = (username ?? '').replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (cleaned.length >= 4) {
      return 'DYN-${cleaned.substring(0, 4).toUpperCase()}26';
    }
    return 'DYN251794';
  }

  void _showReferralHistorySheet(BuildContext context) {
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Referral History',
                  style: AppTextStyles.headlineSmall(context),
                ),
                const SizedBox(height: 6),
                Text(
                  'Friends who joined using your referral code and rewards credited to your wallet.',
                  style: AppTextStyles.bodySmall(context),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Referrals',
                            style: AppTextStyles.labelSmall(context),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$_totalReferrals',
                            style: AppTextStyles.headlineSmall(context),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total Earned',
                            style: AppTextStyles.labelSmall(context),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DynovasFormatters.ngn(_totalBonusNgn),
                            style: AppTextStyles.price(
                              context,
                              baseSize: 16,
                              color: AppColors.ctaCopper,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_friends.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _friends.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: AppColors.hairlineBorder,
                      ),
                      itemBuilder: (ctx, i) {
                        final f = _friends[i];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.warmCream,
                            child: Text(
                              f.fullName.isNotEmpty
                                  ? f.fullName[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.richMahogany,
                              ),
                            ),
                          ),
                          title: Text(
                            f.fullName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '@${f.username}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: f.joinedAt != null
                              ? Text(
                                  DynovasFormatters.shortDate(f.joinedAt!),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                )
                              : null,
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ctaCopper,
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final code =
        _liveCode ??
        ((user?.referralCode != null && user!.referralCode!.isNotEmpty)
            ? user.referralCode!
            : _referralCodeFor(user?.username));

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(
        title: const Text('Referral'),
        actions: [
          IconButton(
            tooltip: 'Refresh referrals',
            onPressed: _loading ? null : _loadReferrals,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(18),
            context.rs(18),
            context.rs(18),
            context.rs(28),
          ),
          children: [
            Text(
              'REFER A FRIEND\nTO WIN',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineLarge(
                context,
              ).copyWith(fontWeight: FontWeight.w500, letterSpacing: 0.6),
            ),
            SizedBox(height: context.rs(26)),

            // Clean branded referral visual graphic in Dynovas copper/caramel
            Center(
              child: Container(
                width: context.rs(220),
                height: context.rs(220),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.warmCaramel.withValues(alpha: 0.35),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: context.rs(124),
                      height: context.rs(170),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.deepEspresso,
                          width: 3,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: context.rs(64),
                            height: context.rs(64),
                            decoration: const BoxDecoration(
                              gradient: AppColors.walletGradient,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.campaign_rounded,
                              color: AppColors.pureWhite,
                              size: 34,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: 66,
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.warmBorder,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 44,
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.softCopperTint,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 24,
                      left: 16,
                      child: _FloatingBadgeIcon(
                        icon: Icons.card_giftcard_rounded,
                        bg: AppColors.ctaCopper,
                      ),
                    ),
                    Positioned(
                      bottom: 28,
                      right: 14,
                      child: _FloatingBadgeIcon(
                        icon: Icons.share_rounded,
                        bg: AppColors.richMahogany,
                      ),
                    ),
                    Positioned(
                      top: 40,
                      right: 16,
                      child: _FloatingBadgeIcon(
                        icon: Icons.stars_rounded,
                        bg: AppColors.warmCaramel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: context.rs(30)),

            // Clean bordered referral code box + Copy button
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.rs(14),
                vertical: context.rs(14),
              ),
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.hairlineBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      code,
                      style: AppTextStyles.titleMedium(
                        context,
                      ).copyWith(letterSpacing: 0.6),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Copied referral code: $code')),
                      );
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.copy_outlined,
                            size: 17,
                            color: AppColors.ctaCopper,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Copy',
                            style: AppTextStyles.labelMedium(
                              context,
                              color: AppColors.ctaCopper,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(14)),

            FilledButton(
              onPressed: () {
                final shareMsg =
                    'Join me on Dynovas Data for fast, affordable mobile data, airtime, Cable TV & NEPA payments! Use my referral code: $code';
                Clipboard.setData(ClipboardData(text: shareMsg));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Invite message copied — paste it in WhatsApp or SMS to share!',
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ctaCopper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Share Code'),
            ),
            SizedBox(height: context.rs(12)),
            FilledButton(
              onPressed: () => _showReferralHistorySheet(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.richMahogany,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Referral History'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingBadgeIcon extends StatelessWidget {
  const _FloatingBadgeIcon({required this.icon, required this.bg});

  final IconData icon;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: AppColors.pureWhite, size: 18),
    );
  }
}
