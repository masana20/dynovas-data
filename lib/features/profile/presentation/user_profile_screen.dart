import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/demo_wallet_provider.dart';

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key});

  String _initialsFor(String? fullName) {
    final cleaned = (fullName ?? '').trim();
    if (cleaned.isEmpty) return 'DD';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final wallet = ref.watch(demoWalletProvider);

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('User Profile')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(16),
            context.rs(16),
            context.rs(28),
          ),
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    width: context.rs(76),
                    height: context.rs(76),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.softCopperTint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.warmCaramel,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      _initialsFor(user?.fullName),
                      style: AppTextStyles.headlineMedium(
                        context,
                        color: AppColors.richMahogany,
                      ),
                    ),
                  ),
                  SizedBox(height: context.rs(12)),
                  Text(
                    user?.fullName ?? 'Dynovas User',
                    style: AppTextStyles.headlineSmall(context),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.ctaCopper,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Verified Account',
                      style: AppTextStyles.badge(
                        context,
                        color: AppColors.pureWhite,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(26)),
            _ProfileDetailRow(
              label: 'Full Name',
              value: user?.fullName ?? 'Dynovas User',
            ),
            _ProfileDetailRow(
              label: 'Username',
              value: user != null ? '@${user.username}' : '@dynovas',
            ),
            _ProfileDetailRow(
              label: 'Email Address',
              value: user?.email ?? ApiConfig.supportEmail,
            ),
            _ProfileDetailRow(
              label: 'Phone Number',
              value: (user != null && user.phone.isNotEmpty)
                  ? user.phone
                  : 'Not set yet',
            ),
            _ProfileDetailRow(
              label: 'Wallet Balance',
              value: DynovasFormatters.ngn(wallet.balanceNgn),
            ),
            _ProfileDetailRow(
              label: 'App Mode',
              value: ApiConfig.kUseMockData ? 'Offline Preview' : 'Live',
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: context.rs(15)),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.warmBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodySmall(context)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleSmall(context),
            ),
          ),
        ],
      ),
    );
  }
}
