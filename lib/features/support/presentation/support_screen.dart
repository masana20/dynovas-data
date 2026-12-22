import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../auth/providers/auth_provider.dart';

class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  void _showContactSheet(BuildContext context) {
    final msgCtrl = TextEditingController();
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
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Contact Support',
                    style: AppTextStyles.headlineSmall(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Send a quick message to the Dynovas Data support desk.',
                    style: AppTextStyles.bodySmall(context),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: msgCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Describe how we can help you...',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Support message recorded (Preview). Live chat activates once backend connects.',
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ctaCopper,
                    ),
                    child: const Text('Send Message'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(msgCtrl.dispose);
  }

  void _showInfoSheet(
    BuildContext context, {
    required String title,
    required String body,
    required String copyValue,
    required String copyLabel,
  }) {
    showModalBottomSheet<void>(
      context: context,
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: AppTextStyles.headlineSmall(context)),
                const SizedBox(height: 6),
                Text(body, style: AppTextStyles.bodySmall(context)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: copyValue));
                          Navigator.of(sheetCtx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Copied $copyValue')),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.ctaCopper,
                        ),
                        child: Text(copyLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final displayName = user?.fullName ?? 'Dynovas User';

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Customer Support')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(14),
            context.rs(16),
            context.rs(28),
          ),
          children: [
            // Support Greeting Row (matching clean minimal reference)
            Row(
              children: [
                Container(
                  width: context.rs(54),
                  height: context.rs(54),
                  decoration: BoxDecoration(
                    color: AppColors.softCopperTint,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.deepEspresso,
                      width: 1.6,
                    ),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: AppColors.richMahogany,
                    size: 28,
                  ),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello $displayName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'How can we help you?',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rs(24)),

            // 3 Full-Width Brand Copper Support Action Buttons
            _SupportActionButton(
              icon: Icons.forum_outlined,
              label: 'Contact Us',
              onTap: () => _showContactSheet(context),
            ),
            SizedBox(height: context.rs(12)),
            _SupportActionButton(
              icon: Icons.dialpad_rounded,
              label: 'Call Us',
              onTap: () => _showInfoSheet(
                context,
                title: 'Call Customer Care',
                body:
                    'Reach our Nigerian customer care desk on +234 800 396 6827 (Mon – Sun, 8 AM – 9 PM WAT).',
                copyValue: '+2348003966827',
                copyLabel: 'Copy Number',
              ),
            ),
            SizedBox(height: context.rs(12)),
            _SupportActionButton(
              icon: Icons.headset_mic_outlined,
              label: 'Account Manager',
              onTap: () => _showInfoSheet(
                context,
                title: 'Dedicated Account Manager',
                body:
                    'For bulk SME data, reseller upgrades, or wallet settlement inquiries, email ${ApiConfig.supportEmail}.',
                copyValue: ApiConfig.supportEmail,
                copyLabel: 'Copy Email',
              ),
            ),
            SizedBox(height: context.rs(30)),

            // Our Email Section
            Text('Our Email', style: AppTextStyles.titleMedium(context)),
            const SizedBox(height: 6),
            InkWell(
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(text: ApiConfig.supportEmail),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Support email copied to clipboard.'),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ApiConfig.supportEmail,
                      style: AppTextStyles.bodyMedium(
                        context,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.copy_outlined,
                      size: 16,
                      color: AppColors.ctaCopper,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportActionButton extends StatelessWidget {
  const _SupportActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.ctaCopper,
        foregroundColor: AppColors.pureWhite,
        minimumSize: Size.fromHeight(context.rs(52)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 20),
      label: Text(label),
    );
  }
}
