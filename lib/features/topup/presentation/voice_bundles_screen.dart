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
  final _ratelPhoneController = TextEditingController();
  final _ratelAmountController = TextEditingController(text: '500');

  String _mode = 'sim'; // 'sim' | 'topup' | 'ratel'
  String _provider = 'KIRANI';
  String _smileAccountType = 'AccountNumber';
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
    _ratelPhoneController.dispose();
    _ratelAmountController.dispose();
    super.dispose();
  }

  Future<void> _buyVirtualSim(VoiceBundlePlan sim) async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;
    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: sim.name,
      recipient: 'Instant Virtual SIM',
      amountNgn: sim.priceNgn,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await runWithProcessingDialog(
        context,
        title: 'Issuing Virtual SIM...',
        subtitle: 'Generating your ${sim.name} credentials. Please wait...',
        task: () => ref
            .read(demoWalletProvider.notifier)
            .purchaseVirtualSim(
              planId: sim.id,
              planName: sim.name,
              providerCode: sim.providerCode,
              priceNgn: sim.priceNgn,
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

  Future<void> _buyPlan(VoiceBundlePlan plan) async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;
    final cleaned = DynovasFormatters.normalizePhone(_phoneController.text);
    if (_provider == 'SMILE' && _smileAccountType == 'AccountNumber') {
      if (cleaned.length < 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a valid Smile Account Number first.'),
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

  Future<void> _buyRatelCaller() async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;
    final cleaned = DynovasFormatters.normalizePhone(
      _ratelPhoneController.text,
    );
    final amount = int.tryParse(_ratelAmountController.text.trim()) ?? 0;
    if (cleaned.length < 10 || cleaned.length > 14) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 11-digit phone number.')),
      );
      return;
    }
    if (amount < 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum Ratel Caller subscription amount is ₦500.'),
        ),
      );
      return;
    }

    final authCred = await showTransactionAuthSheet(
      context: context,
      ref: ref,
      title: 'Ratel Caller ₦$amount',
      recipient: cleaned,
      amountNgn: amount,
    );
    if (authCred == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final tx = await runWithProcessingDialog(
        context,
        title: 'Activating Ratel Caller...',
        subtitle: 'Subscribing $cleaned for ₦$amount. Please wait...',
        task: () => ref
            .read(demoWalletProvider.notifier)
            .purchaseRatelCaller(
              phone: cleaned,
              amountNgn: amount,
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
    final sims = catalog.virtualSimPlans;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Virtual SIMs & Voice')),
      body: SafeArea(
        child: ListView(
          padding: context.pagePadding,
          children: [
            // Top Mode Tabs
            Row(
              children: [
                for (final item in [
                  ('sim', 'Virtual SIM'),
                  ('topup', 'Top-Up'),
                  ('ratel', 'Ratel Caller'),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        onTap: () => setState(() => _mode = item.$1),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _mode == item.$1
                                ? AppColors.richMahogany
                                : AppColors.warmCream,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _mode == item.$1
                                  ? AppColors.richMahogany
                                  : AppColors.hairlineBorder,
                            ),
                          ),
                          child: Text(
                            item.$2,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _mode == item.$1
                                  ? AppColors.pureWhite
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // 1. VIRTUAL SIMS
            if (_mode == 'sim') ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warmContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairlineBorder),
                ),
                child: const Text(
                  'Buy a Ratel, Alpha, Smile, or Kirani Virtual SIM line. Login credentials (email & password) are issued instantly in your receipt.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.richMahogany,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (sims.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No Virtual SIM packages available right now.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...sims.map(
                  (sim) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.hairlineBorder),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.warmContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.sim_card_rounded,
                          color: AppColors.richMahogany,
                        ),
                      ),
                      title: Text(
                        sim.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        sim.category,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            DynovasFormatters.ngn(sim.priceNgn),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: AppColors.richMahogany,
                            ),
                          ),
                          const Text(
                            'Buy →',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.burntCopper,
                            ),
                          ),
                        ],
                      ),
                      onTap: () => _buyVirtualSim(sim),
                    ),
                  ),
                ),
            ],

            // 2. TOP-UP BUNDLES (KIRANI / SMILE / ALPHA)
            if (_mode == 'topup') ...[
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
                                size: 22,
                                color: active
                                    ? AppColors.richMahogany
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                p.label,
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
              const SizedBox(height: 14),
              if (_provider == 'SMILE') ...[
                Row(
                  children: [
                    for (final entry in [
                      ('AccountNumber', 'Smile Account No'),
                      ('PhoneNumber', 'Smile Phone No'),
                    ])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(entry.$2),
                            selected: _smileAccountType == entry.$1,
                            onSelected: (_) =>
                                setState(() => _smileAccountType = entry.$1),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText:
                      _provider == 'SMILE' &&
                          _smileAccountType == 'AccountNumber'
                      ? 'Smile Account Number'
                      : 'Recipient Phone Number',
                  hintText: _provider == 'SMILE'
                      ? 'e.g. 2347020000000'
                      : 'e.g. 08066652565',
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search plans...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              if (plans.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No plans available right now.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...plans.map(
                  (plan) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.hairlineBorder),
                    ),
                    child: ListTile(
                      title: Text(
                        plan.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${plan.duration} • ${plan.category}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: Text(
                        DynovasFormatters.ngn(plan.priceNgn),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.richMahogany,
                        ),
                      ),
                      onTap: () => _buyPlan(plan),
                    ),
                  ),
                ),
            ],

            // 3. RATEL CALLER SUBSCRIPTION
            if (_mode == 'ratel') ...[
              TextField(
                controller: _ratelPhoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Recipient Phone Number',
                  hintText: 'e.g. 08066652565',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ratelAmountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Amount (₦ — Min ₦500)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [500, 1000, 2000, 5000]
                    .map(
                      (amt) => ActionChip(
                        label: Text('₦$amt'),
                        onPressed: () => setState(
                          () => _ratelAmountController.text = '$amt',
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _buyRatelCaller,
                  child: const Text('Activate Ratel Caller'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
