import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../auth/providers/auth_provider.dart';

class SupportChannelItem {
  const SupportChannelItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.value,
    required this.actionUrl,
  });

  final String id;
  final String title;
  final String subtitle;
  final String type;
  final String value;
  final String actionUrl;

  bool get isWhatsApp => type.startsWith('whatsapp');

  factory SupportChannelItem.fromJson(Map<String, dynamic> json) {
    return SupportChannelItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Support').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      type: (json['type'] ?? 'website').toString(),
      value: (json['value'] ?? '').toString(),
      actionUrl: (json['actionUrl'] ?? '').toString(),
    );
  }
}

const _kDefaultSupportChannels = <SupportChannelItem>[
  SupportChannelItem(
    id: 'default-wa-chat',
    title: 'WhatsApp Live Support',
    subtitle: 'Chat directly with Dynovas Customer Care',
    type: 'whatsapp_chat',
    value: '2348003966827',
    actionUrl:
        'https://wa.me/2348003966827?text=Hello%20Dynovas%20Data%20Support%2C%20I%20need%20assistance%20with%20my%20account.',
  ),
  SupportChannelItem(
    id: 'default-email',
    title: 'Email Support Desk',
    subtitle: 'support@dynovasdata.com — Replies within 24 hours',
    type: 'email',
    value: ApiConfig.supportEmail,
    actionUrl: 'mailto:${ApiConfig.supportEmail}',
  ),
];

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  static const _whatsAppGreen = Color(0xFF25D366);
  static const _whatsAppDeep = Color(0xFF128C7E);

  List<SupportChannelItem> _channels = _kDefaultSupportChannels;
  String _supportEmail = ApiConfig.supportEmail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadChannels();
  }

  Future<void> _loadChannels() async {
    if (ApiConfig.kUseMockData) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/catalog/support', auth: false);
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        final rawList = data['channels'];
        final email = data['email']?.toString();
        final parsed = <SupportChannelItem>[];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              parsed.add(SupportChannelItem.fromJson(item));
            }
          }
        }
        if (mounted) {
          setState(() {
            if (email != null && email.isNotEmpty) _supportEmail = email;
            if (parsed.isNotEmpty) _channels = parsed;
            _loading = false;
          });
        }
        return;
      }
    } catch (_) {
      // Keep default fallback channels silently when offline
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openChannel(SupportChannelItem ch) async {
    final rawUrl = ch.actionUrl.trim();
    if (rawUrl.isEmpty) return;

    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;

    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }

    if (!launched && mounted) {
      await Clipboard.setData(ClipboardData(text: ch.value));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open directly. Copied ${ch.value}')),
      );
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'whatsapp_chat':
        return Icons.chat_rounded;
      case 'whatsapp_group':
        return Icons.groups_rounded;
      case 'whatsapp_channel':
        return Icons.campaign_rounded;
      case 'phone':
        return Icons.call_rounded;
      case 'email':
        return Icons.mail_outline_rounded;
      default:
        return Icons.public_rounded;
    }
  }

  String _tagFor(String type) {
    switch (type) {
      case 'whatsapp_chat':
        return 'WhatsApp';
      case 'whatsapp_group':
        return 'Group';
      case 'whatsapp_channel':
        return 'Channel';
      case 'phone':
        return 'Call';
      case 'email':
        return 'Email';
      default:
        return 'Link';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final displayName = user?.fullName ?? 'Dynovas User';

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Customer Support')),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.ctaCopper,
          onRefresh: _loadChannels,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              context.rs(16),
              context.rs(14),
              context.rs(16),
              context.rs(28),
            ),
            children: [
              // Support Greeting Header
              Container(
                padding: EdgeInsets.all(context.rs(16)),
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: context.rs(50),
                      height: context.rs(50),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.warmCaramel.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Icon(
                        Icons.support_agent_rounded,
                        color: AppColors.pureWhite,
                        size: 26,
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
                            style: AppTextStyles.titleMedium(
                              context,
                              color: AppColors.pureWhite,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Chat with us on WhatsApp, join our group/channel, or reach our support desk.',
                            style: AppTextStyles.bodySmall(
                              context,
                              color: AppColors.pureWhite.withValues(
                                alpha: 0.82,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: context.rs(18)),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(
                    minHeight: 2.5,
                    color: AppColors.ctaCopper,
                    backgroundColor: AppColors.softCopperTint,
                  ),
                ),

              // Dynamic WhatsApp, Group, Channel, Call & Email Buttons
              for (final ch in _channels) ...[
                _SupportChannelCard(
                  icon: _iconFor(ch.type),
                  title: ch.title,
                  subtitle: ch.subtitle,
                  tag: _tagFor(ch.type),
                  isWhatsApp: ch.isWhatsApp,
                  whatsAppGreen: _whatsAppGreen,
                  whatsAppDeep: _whatsAppDeep,
                  onTap: () => _openChannel(ch),
                ),
                SizedBox(height: context.rs(10)),
              ],

              SizedBox(height: context.rs(14)),

              // Official Email Copy Strip
              Container(
                padding: EdgeInsets.all(context.rs(14)),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Official Support Email',
                            style: AppTextStyles.labelSmall(context),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _supportEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleSmall(
                              context,
                              color: AppColors.deepEspresso,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _supportEmail));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Support email copied to clipboard.'),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.copy_outlined, size: 15),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportChannelCard extends StatelessWidget {
  const _SupportChannelCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.isWhatsApp,
    required this.whatsAppGreen,
    required this.whatsAppDeep,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String tag;
  final bool isWhatsApp;
  final Color whatsAppGreen;
  final Color whatsAppDeep;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = isWhatsApp
        ? whatsAppGreen.withValues(alpha: 0.09)
        : AppColors.warmCream;
    final borderColor = isWhatsApp
        ? whatsAppGreen.withValues(alpha: 0.4)
        : AppColors.warmBorder;
    final iconBg = isWhatsApp ? whatsAppGreen : AppColors.ctaCopper;
    final accentText = isWhatsApp ? whatsAppDeep : AppColors.richMahogany;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: EdgeInsets.all(context.rs(13)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: context.rs(44),
                height: context.rs(44),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.pureWhite, size: 22),
              ),
              SizedBox(width: context.rs(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleSmall(
                              context,
                              color: AppColors.deepEspresso,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          margin: const EdgeInsets.only(top: 1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isWhatsApp
                                ? whatsAppGreen.withValues(alpha: 0.18)
                                : AppColors.softCopperTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            tag,
                            style: AppTextStyles.badge(
                              context,
                              color: accentText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.open_in_new_rounded, size: 18, color: accentText),
            ],
          ),
        ),
      ),
    );
  }
}
