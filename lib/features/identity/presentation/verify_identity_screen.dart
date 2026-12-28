import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../../shared/widgets/transaction_result_dialog.dart';
import '../../home/providers/demo_wallet_provider.dart';
import 'identity_slip_sample_sheet.dart';

class IdentitySlipOption {
  const IdentitySlipOption({required this.code, required this.label});

  final String code;
  final String label;

  factory IdentitySlipOption.fromJson(Map<String, dynamic> json) {
    return IdentitySlipOption(
      code: (json['code'] ?? 'report').toString(),
      label: (json['label'] ?? 'Verification Report (PDF)').toString(),
    );
  }
}

class IdentityServiceItem {
  const IdentityServiceItem({
    required this.planId,
    required this.code,
    required this.providerCode,
    required this.category,
    required this.name,
    required this.priceNgn,
    required this.inputLabel,
    required this.inputPlaceholder,
    required this.helperText,
    required this.defaultSlipType,
    required this.isNin,
    required this.availableSlips,
    this.badge,
  });

  final String planId;
  final String code;
  final String providerCode;
  final String category;
  final String name;
  final String? badge;
  final int priceNgn;
  final String inputLabel;
  final String inputPlaceholder;
  final String helperText;
  final String defaultSlipType;
  final bool isNin;
  final List<IdentitySlipOption> availableSlips;

  bool get isNinOrBvn => providerCode == 'NIN' || providerCode == 'BVN';

  factory IdentityServiceItem.fromJson(Map<String, dynamic> json) {
    final slipsRaw = json['availableSlips'];
    final slips = slipsRaw is List
        ? slipsRaw
              .whereType<Map>()
              .map(
                (m) =>
                    IdentitySlipOption.fromJson(Map<String, dynamic>.from(m)),
              )
              .toList()
        : const <IdentitySlipOption>[];
    return IdentityServiceItem(
      planId: (json['planId'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      providerCode: (json['providerCode'] ?? '').toString().toUpperCase(),
      category: (json['category'] ?? 'Identity').toString(),
      name: (json['name'] ?? '').toString(),
      badge: json['badge']?.toString(),
      priceNgn: json['priceNgn'] is num ? (json['priceNgn'] as num).round() : 0,
      inputLabel: (json['inputLabel'] ?? 'ID Number').toString(),
      inputPlaceholder: (json['inputPlaceholder'] ?? '').toString(),
      helperText: (json['helperText'] ?? '').toString(),
      defaultSlipType: (json['defaultSlipType'] ?? 'report').toString(),
      isNin: json['isNin'] == true,
      availableSlips: slips,
    );
  }
}

const List<IdentityServiceItem> _fallbackIdentityServices = [
  IdentityServiceItem(
    planId: 'identity_nin_premium',
    code: 'nin_premium',
    providerCode: 'NIN',
    category: 'NIN Slip',
    name: 'NIN Verification + Premium Plastic Slip',
    badge: 'Popular',
    priceNgn: 350,
    inputLabel: '11-Digit NIN Number',
    inputPlaceholder: 'e.g. 12345678901',
    helperText:
        'Instant NIMC lookup + downloadable Premium plastic-card NIN Slip PDF.',
    defaultSlipType: 'premium_slip',
    isNin: true,
    availableSlips: [
      IdentitySlipOption(code: 'premium_slip', label: 'Premium NIN Slip (PDF)'),
      IdentitySlipOption(
        code: 'standard_slip',
        label: 'Standard NIN Slip (PDF)',
      ),
      IdentitySlipOption(code: 'regular_slip', label: 'Regular NIN Slip (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_nin_standard',
    code: 'nin_standard',
    providerCode: 'NIN',
    category: 'NIN Slip',
    name: 'NIN Verification + Standard Slip',
    priceNgn: 250,
    inputLabel: '11-Digit NIN Number',
    inputPlaceholder: 'e.g. 12345678901',
    helperText: 'Instant NIMC lookup + downloadable Standard NIN Slip PDF.',
    defaultSlipType: 'standard_slip',
    isNin: true,
    availableSlips: [
      IdentitySlipOption(
        code: 'standard_slip',
        label: 'Standard NIN Slip (PDF)',
      ),
      IdentitySlipOption(code: 'regular_slip', label: 'Regular NIN Slip (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_nin_regular',
    code: 'nin_regular',
    providerCode: 'NIN',
    category: 'NIN Slip',
    name: 'NIN Verification + Regular Slip',
    badge: 'Cheapest',
    priceNgn: 200,
    inputLabel: '11-Digit NIN Number',
    inputPlaceholder: 'e.g. 12345678901',
    helperText: 'Instant NIMC lookup + downloadable Regular NIN Slip PDF.',
    defaultSlipType: 'regular_slip',
    isNin: true,
    availableSlips: [
      IdentitySlipOption(code: 'regular_slip', label: 'Regular NIN Slip (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_nin_phone',
    code: 'nin_phone',
    providerCode: 'NIN',
    category: 'NIN by Phone',
    name: 'NIN Lookup by Phone Number',
    priceNgn: 250,
    inputLabel: 'NIN-Linked Phone Number',
    inputPlaceholder: 'e.g. 08012345678',
    helperText: 'Find and verify a NIN using the linked Nigerian phone number.',
    defaultSlipType: 'standard_slip',
    isNin: true,
    availableSlips: [
      IdentitySlipOption(code: 'premium_slip', label: 'Premium NIN Slip (PDF)'),
      IdentitySlipOption(
        code: 'standard_slip',
        label: 'Standard NIN Slip (PDF)',
      ),
      IdentitySlipOption(code: 'regular_slip', label: 'Regular NIN Slip (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_bvn_basic',
    code: 'bvn_basic',
    providerCode: 'BVN',
    category: 'BVN Verify',
    name: 'BVN Basic Verification + PDF Report',
    badge: 'Popular',
    priceNgn: 250,
    inputLabel: '11-Digit BVN Number',
    inputPlaceholder: 'e.g. 22123456789',
    helperText:
        'Verify BVN holder details and download PDF verification report.',
    defaultSlipType: 'report',
    isNin: false,
    availableSlips: [
      IdentitySlipOption(code: 'report', label: 'Verification Report (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_bvn_premium',
    code: 'bvn_premium',
    providerCode: 'BVN',
    category: 'BVN Verify',
    name: 'BVN Premium Verification + Full Profile',
    priceNgn: 650,
    inputLabel: '11-Digit BVN Number',
    inputPlaceholder: 'e.g. 22123456789',
    helperText:
        'Full BVN profile with photo, address & downloadable PDF report.',
    defaultSlipType: 'report',
    isNin: false,
    availableSlips: [
      IdentitySlipOption(code: 'report', label: 'Verification Report (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_cac',
    code: 'cac',
    providerCode: 'CAC',
    category: 'Business KYC',
    name: 'CAC Business Registration Verify',
    priceNgn: 500,
    inputLabel: 'CAC RC / BN Number',
    inputPlaceholder: 'e.g. RC1234567 or BN1234567',
    helperText: 'Verify Nigerian company status & directors with PDF report.',
    defaultSlipType: 'report',
    isNin: false,
    availableSlips: [
      IdentitySlipOption(code: 'report', label: 'Verification Report (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_tin',
    code: 'tin',
    providerCode: 'TIN',
    category: 'Tax KYC',
    name: 'TIN Tax Identification Verify',
    priceNgn: 500,
    inputLabel: 'Tax Identification Number (TIN)',
    inputPlaceholder: 'e.g. 12345678-0001',
    helperText: 'Verify FIRS/JTB taxpayer registration with PDF report.',
    defaultSlipType: 'report',
    isNin: false,
    availableSlips: [
      IdentitySlipOption(code: 'report', label: 'Verification Report (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_drivers_licence',
    code: 'drivers_licence',
    providerCode: 'DL',
    category: 'Government ID',
    name: 'Driver\'s Licence Verification',
    priceNgn: 550,
    inputLabel: 'FRSC Licence Number',
    inputPlaceholder: 'e.g. KNO12345AA12',
    helperText: 'Verify Nigerian FRSC Driver\'s Licence with PDF report.',
    defaultSlipType: 'report',
    isNin: false,
    availableSlips: [
      IdentitySlipOption(code: 'report', label: 'Verification Report (PDF)'),
    ],
  ),
  IdentityServiceItem(
    planId: 'identity_voters_card',
    code: 'voters_card',
    providerCode: 'VIN',
    category: 'Government ID',
    name: 'Voter\'s Card (VIN) Verification',
    priceNgn: 500,
    inputLabel: 'Voter Identification Number (VIN)',
    inputPlaceholder: 'e.g. 90F5B12345678901234',
    helperText: 'Verify INEC Permanent Voter\'s Card details with PDF report.',
    defaultSlipType: 'report',
    isNin: false,
    availableSlips: [
      IdentitySlipOption(code: 'report', label: 'Verification Report (PDF)'),
    ],
  ),
];

const List<({String value, String label})> _verificationReasons = [
  (value: 'kycVerification', label: 'KYC Identity Verification'),
  (value: 'accountOpening', label: 'Account Opening / Onboarding'),
  (value: 'financialProducts', label: 'Financial Service Application'),
  (value: 'employmentScreening', label: 'Employment Screening'),
  (value: 'fraudPrevention', label: 'Fraud Prevention'),
  (value: 'regulatoryCompliance', label: 'Regulatory Compliance'),
];

class _VerificationResultView {
  const _VerificationResultView({
    required this.transaction,
    required this.verification,
    required this.availableSlips,
  });

  final DemoTransaction transaction;
  final Map<String, dynamic> verification;
  final List<IdentitySlipOption> availableSlips;
}

/// Clean directory screen for Verify Identity.
/// Tapping any service card opens a focused bottom sheet with ONLY that
/// service's required inputs, optional cross-match fields, sample preview,
/// NDPA consent, and Verify CTA.
class VerifyIdentityScreen extends ConsumerStatefulWidget {
  const VerifyIdentityScreen({super.key});

  @override
  ConsumerState<VerifyIdentityScreen> createState() =>
      _VerifyIdentityScreenState();
}

class _VerifyIdentityScreenState extends ConsumerState<VerifyIdentityScreen> {
  final _scrollController = ScrollController();

  List<IdentityServiceItem> _services = _fallbackIdentityServices;
  String _disclaimer =
      'Dynovas Data is an independent commercial identity verification service and is not affiliated with NIMC, NIBSS, CAC, FRSC, or INEC.';
  bool _loadingServices = true;
  String _groupFilter = 'ALL'; // ALL | NIN | BVN | OTHER
  String? _downloadingKey;
  _VerificationResultView? _outcome;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    final api = ref.read(apiClientProvider);
    if (api.useMockMode) {
      if (mounted) setState(() => _loadingServices = false);
      return;
    }

    try {
      final res = await api.get('/identity/services');
      final data = res['data'];
      if (data is Map) {
        final rawList = data['services'];
        if (rawList is List && rawList.isNotEmpty) {
          final parsed = rawList
              .whereType<Map>()
              .map(
                (m) =>
                    IdentityServiceItem.fromJson(Map<String, dynamic>.from(m)),
              )
              .toList();
          if (mounted && parsed.isNotEmpty) {
            setState(() {
              _services = parsed;
              final d = data['disclaimer']?.toString().trim();
              if (d != null && d.isNotEmpty) _disclaimer = d;
            });
          }
        }
      }
    } catch (_) {
      // Keep fallback list so UI remains usable
    } finally {
      if (mounted) setState(() => _loadingServices = false);
    }
  }

  List<IdentityServiceItem> get _filteredServices {
    return _services.where((s) {
      if (_groupFilter == 'ALL') return true;
      if (_groupFilter == 'NIN') return s.providerCode == 'NIN';
      if (_groupFilter == 'BVN') return s.providerCode == 'BVN';
      return s.providerCode != 'NIN' && s.providerCode != 'BVN';
    }).toList();
  }

  Future<void> _openServiceFormSheet(IdentityServiceItem service) async {
    final result = await showModalBottomSheet<_VerificationResultView>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) =>
          _IdentityServiceFormSheet(service: service, disclaimer: _disclaimer),
    );

    if (result != null && mounted) {
      setState(() => _outcome = result);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    }
  }

  Rect _shareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return const Rect.fromLTWH(0, 0, 100, 100);
  }

  Future<void> _downloadAndSharePdf({
    required String txId,
    required String slipType,
    required String label,
  }) async {
    final key = '${txId}_$slipType';
    if (_downloadingKey != null) return;
    setState(() => _downloadingKey = key);

    try {
      final api = ref.read(apiClientProvider);
      if (api.useMockMode) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Preview mode: $label ready to download.')),
        );
        return;
      }

      final bytes = await api.getBytes(
        '/identity/results/$txId/pdf',
        query: {'slipType': slipType},
      );
      if (bytes.isEmpty) {
        throw const ApiException(
          message: 'Received an empty PDF file from verification provider.',
        );
      }

      final dir = await getTemporaryDirectory();
      final shortId = txId.length > 6 ? txId.substring(txId.length - 6) : txId;
      final fileName = 'dynovas_${slipType}_$shortId.pdf';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      await Share.shareXFiles([
        XFile(file.path, mimeType: 'application/pdf', name: fileName),
      ], sharePositionOrigin: _shareOrigin());
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not download $label. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _downloadingKey = null);
    }
  }

  Uint8List? _tryDecodeBase64Photo(dynamic raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    try {
      final cleaned = raw.contains(',') ? raw.split(',').last : raw.trim();
      return base64Decode(cleaned);
    } catch (_) {
      return null;
    }
  }

  String _formatFieldLabel(String key) {
    return key
        .replaceAll('_', ' ')
        .split(' ')
        .where((s) => s.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  IconData _iconForProvider(String code) {
    switch (code.toUpperCase()) {
      case 'NIN':
        return Icons.badge_outlined;
      case 'BVN':
        return Icons.account_balance_outlined;
      case 'CAC':
        return Icons.business_center_outlined;
      case 'TIN':
        return Icons.receipt_long_outlined;
      case 'DL':
        return Icons.directions_car_outlined;
      case 'VIN':
        return Icons.how_to_vote_outlined;
      default:
        return Icons.verified_user_outlined;
    }
  }

  Widget _buildOutcomeCard(BuildContext context, _VerificationResultView out) {
    final photoBytes = _tryDecodeBase64Photo(out.verification['photo']);
    final fields = out.verification.entries
        .where(
          (e) =>
              e.key != 'photo' &&
              e.key != 'signature' &&
              e.value != null &&
              e.value is! Map &&
              e.value is! List &&
              e.value.toString().trim().isNotEmpty,
        )
        .toList();

    return Container(
      key: const Key('identity_verified_result_card'),
      margin: EdgeInsets.only(bottom: context.rs(18)),
      padding: EdgeInsets.all(context.rs(16)),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.success, width: 1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (photoBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    photoBytes,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFFE8F7EE),
                      child: Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                )
              else
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFFE8F7EE),
                  child: Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.success,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F7EE),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'VERIFIED SUCCESSFULLY',
                        style: AppTextStyles.badge(
                          context,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      out.transaction.title,
                      style: AppTextStyles.titleSmall(context),
                    ),
                    Text(
                      'Ref: ${out.transaction.reference}',
                      style: AppTextStyles.bodySmall(context),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _outcome = null),
                child: const Text('Dismiss'),
              ),
            ],
          ),
          if (fields.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.hairlineBorder),
              ),
              child: Column(
                children: fields
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                _formatFieldLabel(entry.key),
                                style: AppTextStyles.bodySmall(
                                  context,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: Text(
                                entry.value.toString(),
                                textAlign: TextAlign.right,
                                style: AppTextStyles.labelMedium(
                                  context,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          if (out.availableSlips.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Download Official Output File (PDF)',
              style: AppTextStyles.labelMedium(
                context,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: out.availableSlips.map((slip) {
                final key = '${out.transaction.id}_${slip.code}';
                final busy = _downloadingKey == key;
                return ElevatedButton.icon(
                  key: Key('download_slip_${slip.code}'),
                  onPressed: _downloadingKey != null
                      ? null
                      : () => _downloadAndSharePdf(
                          txId: out.transaction.id,
                          slipType: slip.code,
                          label: slip.label,
                        ),
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: Text(busy ? 'Preparing PDF...' : slip.label),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ctaCopper,
                    foregroundColor: AppColors.pureWhite,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final pastIdentityTxs = wallet.transactions
        .where((tx) => tx.category == TransactionCategory.identity)
        .take(6)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Verify Identity')),
      body: SafeArea(
        child: ListView(
          controller: _scrollController,
          padding: context.pagePadding,
          children: [
            if (_outcome != null) _buildOutcomeCard(context, _outcome!),

            // Compact subtitle + wallet pill
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Select a verification service to enter details & download official PDF slips.',
                    style: AppTextStyles.bodySmall(context),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softCopperTint,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    DynovasFormatters.ngn(wallet.balanceNgn),
                    style: AppTextStyles.labelMedium(
                      context,
                      color: AppColors.ctaCopper,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rs(12)),

            // Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in const [
                    ('ALL', 'All Services'),
                    ('NIN', 'NIN Slips'),
                    ('BVN', 'BVN Verify'),
                    ('OTHER', 'CAC / TIN / IDs'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _groupFilter == entry.$1,
                        onSelected: (_) =>
                            setState(() => _groupFilter = entry.$1),
                        selectedColor: AppColors.deepEspresso,
                        labelStyle: TextStyle(
                          color: _groupFilter == entry.$1
                              ? AppColors.pureWhite
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: context.rs(12)),

            // Clean Service Directory Cards (Tap -> Focused Form Bottom Sheet)
            if (_loadingServices)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Column(
                children: _filteredServices.map((svc) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.pureWhite,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.hairlineBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: Key('identity_service_${svc.planId}'),
                        onTap: () => _openServiceFormSheet(svc),
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.softCopperTint,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  _iconForProvider(svc.providerCode),
                                  color: AppColors.ctaCopper,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          svc.category.toUpperCase(),
                                          style: AppTextStyles.badge(
                                            context,
                                            color: AppColors.ctaCopper,
                                          ),
                                        ),
                                        if (svc.badge != null) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.ctaCopper,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              svc.badge!,
                                              style: const TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      svc.name,
                                      style: AppTextStyles.labelLarge(
                                        context,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      svc.helperText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall(context),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        DynovasFormatters.ngn(svc.priceNgn),
                                        style: AppTextStyles.titleSmall(
                                          context,
                                          color: AppColors.ctaCopper,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  InkWell(
                                    key: Key('sample_btn_${svc.planId}'),
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () => showIdentitySlipSampleSheet(
                                      context,
                                      initialSlipType: svc.defaultSlipType,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.warmCream,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: AppColors.hairlineBorder,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.visibility_outlined,
                                            size: 12,
                                            color: AppColors.ctaCopper,
                                          ),
                                          SizedBox(width: 3),
                                          Text(
                                            'Sample',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.ctaCopper,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

            // Recent Identity Verifications (Re-download PDF anytime)
            if (pastIdentityTxs.isNotEmpty) ...[
              SizedBox(height: context.rs(16)),
              Text(
                'Recent Identity Verifications',
                style: AppTextStyles.titleSmall(context),
              ),
              SizedBox(height: context.rs(8)),
              Material(
                color: AppColors.pureWhite,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.hairlineBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: pastIdentityTxs.map((tx) {
                    final hasPdf =
                        tx.normalizedStatus == 'successful' &&
                        tx.meta['fuwaResultId'] != null;
                    final defaultSlip = (tx.meta['defaultSlipType'] ?? 'report')
                        .toString();
                    return ListTile(
                      dense: true,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.softCopperTint,
                        child: Icon(
                          Icons.verified_user_outlined,
                          color: AppColors.ctaCopper,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        tx.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelLarge(context),
                      ),
                      subtitle: Text(
                        '${tx.recipient} • ${tx.status}',
                        style: AppTextStyles.bodySmall(context),
                      ),
                      trailing: hasPdf
                          ? TextButton.icon(
                              onPressed: _downloadingKey != null
                                  ? null
                                  : () => _downloadAndSharePdf(
                                      txId: tx.id,
                                      slipType: defaultSlip,
                                      label: tx.title,
                                    ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 16,
                              ),
                              label: const Text('PDF'),
                            )
                          : null,
                    );
                  }).toList(),
                ),
              ),
            ],

            SizedBox(height: context.rs(16)),
            Text(
              '$_disclaimer Failed or not-found lookups are automatically refunded to your Dynovas wallet.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall(
                context,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: context.rs(24)),
          ],
        ),
      ),
    );
  }
}

class _IdentityServiceFormSheet extends ConsumerStatefulWidget {
  const _IdentityServiceFormSheet({
    required this.service,
    required this.disclaimer,
  });

  final IdentityServiceItem service;
  final String disclaimer;

  @override
  ConsumerState<_IdentityServiceFormSheet> createState() =>
      _IdentityServiceFormSheetState();
}

class _IdentityServiceFormSheetState
    extends ConsumerState<_IdentityServiceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();

  String _reason = 'kycVerification';
  bool _consentChecked = false;
  bool _showOptionalFields = false;
  bool _submitting = false;
  String? _consentError;

  @override
  void dispose() {
    _identifierController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_submitting || !_formKey.currentState!.validate()) return;

    if (!_consentChecked) {
      setState(
        () => _consentError =
            'Please confirm subject consent (NDPA requirement) before continuing.',
      );
      return;
    }
    setState(() => _consentError = null);

    final svc = widget.service;
    final identifier = _identifierController.text.trim();

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: svc.name,
      recipient: identifier,
      amountNgn: svc.priceNgn,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final resultData = await runWithProcessingDialog(
        context,
        title: 'Verifying Identity...',
        subtitle: 'Running ${svc.name}. Please wait...',
        task: () => ref
            .read(demoWalletProvider.notifier)
            .verifyIdentity(
              planId: svc.planId,
              serviceName: svc.name,
              providerCode: svc.providerCode,
              priceNgn: svc.priceNgn,
              identifier: identifier,
              firstname: _firstNameController.text.trim(),
              lastname: _lastNameController.text.trim(),
              dob: _dobController.text.trim(),
              reason: _reason,
              authCred: authCred,
            ),
      );

      if (!mounted) return;
      final tx = resultData['transaction'] as DemoTransaction;
      if (tx.normalizedStatus != 'successful') {
        await showTransactionErrorDialog(
          context,
          message:
              tx.failureReason ??
              'Verification failed. Your Dynovas wallet has been refunded automatically.',
        );
        return;
      }

      final verifMap = resultData['verification'] is Map
          ? Map<String, dynamic>.from(resultData['verification'] as Map)
          : <String, dynamic>{};
      final rawSlips = resultData['availableSlips'];
      final slips = rawSlips is List
          ? rawSlips
                .whereType<Map>()
                .map(
                  (m) =>
                      IdentitySlipOption.fromJson(Map<String, dynamic>.from(m)),
                )
                .toList()
          : svc.availableSlips;

      Navigator.of(context).pop(
        _VerificationResultView(
          transaction: tx,
          verification: verifMap,
          availableSlips: slips,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      await showTransactionErrorDialog(context, message: e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = widget.service;
    final wallet = ref.watch(demoWalletProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomInset + 18),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairlineBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Header with selected service name, price, and close button
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          svc.category.toUpperCase(),
                          style: AppTextStyles.badge(
                            context,
                            color: AppColors.ctaCopper,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          svc.name,
                          style: AppTextStyles.titleMedium(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DynovasFormatters.ngn(svc.priceNgn),
                        style: AppTextStyles.titleMedium(
                          context,
                          color: AppColors.ctaCopper,
                        ),
                      ),
                      Text(
                        'Bal: ${DynovasFormatters.ngn(wallet.balanceNgn)}',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Sample Output Preview Bar right at top of sheet
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairlineBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 18,
                      color: AppColors.ctaCopper,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'PDF Output: ${svc.defaultSlipType.replaceAll('_', ' ').toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium(
                          context,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('identity_view_sample_btn'),
                      onPressed: () => showIdentitySlipSampleSheet(
                        context,
                        initialSlipType: svc.defaultSlipType,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 15),
                      label: const Text('Sample'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Required Identifier Field
              TextFormField(
                key: const Key('identity_identifier_field'),
                controller: _identifierController,
                autofocus: true,
                keyboardType:
                    svc.providerCode == 'NIN' || svc.providerCode == 'BVN'
                    ? TextInputType.number
                    : TextInputType.text,
                inputFormatters:
                    svc.providerCode == 'NIN' || svc.providerCode == 'BVN'
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                decoration: InputDecoration(
                  labelText: '${svc.inputLabel} *',
                  hintText: svc.inputPlaceholder,
                  helperText: svc.helperText,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
                validator: (val) {
                  final v = (val ?? '').trim();
                  if (v.isEmpty) return 'Please enter ${svc.inputLabel}';
                  if ((svc.code == 'nin_regular' ||
                          svc.code == 'nin_standard' ||
                          svc.code == 'nin_premium' ||
                          svc.providerCode == 'BVN') &&
                      v.length != 11) {
                    return 'Must be exactly 11 digits';
                  }
                  if (svc.code == 'nin_phone' && v.length < 10) {
                    return 'Enter a valid Nigerian phone number';
                  }
                  return null;
                },
              ),

              // Optional Name / DOB cross-check toggle for NIN / BVN
              if (svc.isNinOrBvn) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(
                      () => _showOptionalFields = !_showOptionalFields,
                    ),
                    icon: Icon(
                      _showOptionalFields
                          ? Icons.expand_less_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _showOptionalFields
                          ? 'Hide Optional Match Fields'
                          : 'Add Optional Name / DOB Match',
                    ),
                  ),
                ),
                if (_showOptionalFields) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _firstNameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'First Name',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _lastNameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Last Name',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _dobController,
                    decoration: const InputDecoration(
                      labelText: 'Date of Birth (YYYY-MM-DD)',
                      hintText: '1995-05-12',
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _reason,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Verification Purpose',
                  prefixIcon: Icon(Icons.assignment_outlined, size: 20),
                ),
                items: _verificationReasons
                    .map(
                      (r) => DropdownMenuItem<String>(
                        value: r.value,
                        child: Text(r.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _reason = v);
                },
              ),

              const SizedBox(height: 12),
              Material(
                color: AppColors.softCopperTint,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE8C5A8)),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  key: const Key('identity_consent_checkbox'),
                  value: _consentChecked,
                  onChanged: (v) => setState(() {
                    _consentChecked = v ?? false;
                    if (_consentChecked) _consentError = null;
                  }),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.ctaCopper,
                  title: Text(
                    'I confirm that I am verifying my own identity or have obtained the explicit consent of the ID holder in accordance with NDPA data-protection rules.',
                    style: AppTextStyles.bodySmall(
                      context,
                      color: AppColors.deepEspresso,
                    ),
                  ),
                ),
              ),
              if (_consentError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _consentError!,
                  style: AppTextStyles.bodySmall(
                    context,
                    color: AppColors.error,
                  ),
                ),
              ],

              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  key: const Key('identity_verify_submit_btn'),
                  onPressed: _submitting ? null : _submit,
                  icon: const Icon(Icons.verified_user_rounded, size: 20),
                  label: Text(
                    'Verify Now (${DynovasFormatters.ngn(svc.priceNgn)})',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Failed or not-found lookups are automatically refunded to your Dynovas wallet.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall(
                  context,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
