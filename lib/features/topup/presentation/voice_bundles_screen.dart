import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/catalog_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../../shared/widgets/transaction_result_dialog.dart';
import '../../home/providers/demo_wallet_provider.dart';

class VoiceBundlesScreen extends ConsumerStatefulWidget {
  const VoiceBundlesScreen({super.key});

  @override
  ConsumerState<VoiceBundlesScreen> createState() => _VoiceBundlesScreenState();
}

class _VoiceBundlesScreenState extends ConsumerState<VoiceBundlesScreen> {
  final _phoneController = TextEditingController();
  final _searchController = TextEditingController();

  String _provider = 'KIRANI';
  String _smileAccountType = 'PhoneNumber';
  String _search = '';
  bool _submitting = false;

  static const _providers = [
    (code: 'KIRANI', label: 'Kirani Mins', icon: Icons.phone_in_talk_rounded),
    (code: 'SMILE', label: 'Smile 4G', icon: Icons.wifi_tethering_rounded),
    (code: 'ALPHA', label: 'Alpha Caller', icon: Icons.dialer_sip_rounded),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(catalogProvider.notifier).syncFromBackend();
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _buyPlan(VoiceBundlePlan plan) async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;
    final cleaned = DynovasFormatters.normalizePhone(_phoneController.text);
    if (_provider == 'SMILE' && _smileAccountType == 'AccountNumber') {
      if (cleaned.length != 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a valid 10-digit Smile Account Number first.'),
          ),
        );
        return;
      }
    } else if (cleaned.length < 10 || cleaned.length > 14) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 11-digit recipient phone number first.'),
        ),
      );
      return;
    }

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: plan.name,
      recipient: cleaned,
      amountNgn: plan.priceNgn,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await runWithProcessingDialog(
        context,
        title: 'Processing Order...',
        subtitle: 'Delivering ${plan.name} to $cleaned. Please wait...',
        task: () => ref
            .read(demoWalletProvider.notifier)
            .purchaseVoiceBundle(
              planId: plan.id,
              planName: plan.name,
              providerCode: plan.providerCode,
              priceNgn: plan.priceNgn,
              phone: cleaned,
              accountType: _smileAccountType,
              authCred: authCred,
            ),
      );
      if (!mounted) return;
      await showTransactionResultDialog(context, transaction: tx);
    } on ApiException catch (e) {
      if (!mounted) return;
      await showTransactionErrorDialog(context, message: e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final q = _search.trim().toLowerCase();
    final plans = catalog.voiceBundlePlans.where((p) {
      if (p.providerCode.toUpperCase() != _provider) return false;
      if (q.isEmpty) return true;
      return '${p.name} ${p.duration}'.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Smile, Kirani & Alpha')),
      body: SafeArea(
        child: ListView(
          padding: context.pagePadding,
          children: [
            // 3 Provider Tabs
            Row(
              children: _providers.map((p) {
                final active = _provider == p.code;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      onTap: () => setState(() {
                        _provider = p.code;
                        _search = '';
                        _searchController.clear();
                      }),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.warmContainer
                              : AppColors.warmCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active
                                ? AppColors.richMahogany
                                : AppColors.hairlineBorder,
                            width: active ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              p.icon,
                              size: 20,
                              color: active
                                  ? AppColors.richMahogany
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? AppColors.richMahogany
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: context.rs(14)),

            // Smile Account Type Toggle
            if (_provider == 'SMILE') ...[
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Phone Number'),
                      selected: _smileAccountType == 'PhoneNumber',
                      onSelected: (_) =>
                          setState(() => _smileAccountType = 'PhoneNumber'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Account Number'),
                      selected: _smileAccountType == 'AccountNumber',
                      onSelected: (_) =>
                          setState(() => _smileAccountType = 'AccountNumber'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: context.rs(10)),
            ],

            // Recipient Input
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText:
                    _provider == 'SMILE' && _smileAccountType == 'AccountNumber'
                    ? '10-Digit Smile Account Number'
                    : 'Recipient Phone Number',
                hintText: _provider == 'SMILE'
                    ? 'e.g. 07020000000'
                    : 'e.g. 08031234567',
                prefixIcon: const Icon(
                  Icons.phone_rounded,
                  color: AppColors.richMahogany,
                ),
                filled: true,
                fillColor: AppColors.warmCream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            SizedBox(height: context.rs(10)),

            // Search Plans
            TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Search plans...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                filled: true,
                fillColor: AppColors.pureWhite,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.hairlineBorder),
                ),
              ),
            ),
            SizedBox(height: context.rs(14)),

            if (catalog.loading && plans.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (plans.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'No active plans available for this provider right now.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.45,
                ),
                itemCount: plans.length,
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  return InkWell(
                    onTap: _submitting ? null : () => _buyPlan(plan),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.hairlineBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                plan.duration,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            DynovasFormatters.ngn(plan.priceNgn),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.richMahogany,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
