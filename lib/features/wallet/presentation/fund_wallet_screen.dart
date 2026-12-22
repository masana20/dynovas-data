import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/bottom_sheet_picker.dart';
import '../../../shared/widgets/demo_mode_banner.dart';
import '../../history/presentation/history_screen.dart';
import '../../home/providers/demo_wallet_provider.dart';

enum _FundingTab { bankTransfer, onlineCheckout }

/// Dedicated Fund Wallet screen supporting:
/// 1. Automated Bank Transfer (Dedicated Virtual Accounts: Moniepoint, Wema, PalmPay, Sterling)
/// 2. Online Card / USSD / Gateway Checkout (Monnify, Paystack, Manual Deposit)
class FundWalletScreen extends ConsumerStatefulWidget {
  const FundWalletScreen({super.key});

  @override
  ConsumerState<FundWalletScreen> createState() => _FundWalletScreenState();
}

class _FundWalletScreenState extends ConsumerState<FundWalletScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _amountController = TextEditingController(text: '5000');

  _FundingTab _activeTab = _FundingTab.bankTransfer;
  String? _selectedBankId;
  FundingGateway _selectedGateway = FundingGateway.monnify;
  int _selectedPreset = 5000;
  bool _submitting = false;
  DemoTransaction? _lastFunding;

  @override
  void dispose() {
    _scrollController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _selectPreset(int amount) {
    setState(() {
      _selectedPreset = amount;
      _amountController.text = amount.toString();
    });
  }

  void _copyAccountNumber(VirtualBankAccount bank) {
    Clipboard.setData(ClipboardData(text: bank.accountNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${bank.bankName} account number (${bank.accountNumber}).',
        ),
      ),
    );
  }

  Future<void> _recordPreviewDeposit({
    required int amountNgn,
    required String title,
    required String provider,
    String gateway = 'VIRTUAL_ACCOUNT',
  }) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final tx = await ref
          .read(demoWalletProvider.notifier)
          .fundWalletPreview(
            amountNgn: amountNgn,
            title: title,
            provider: provider,
            gateway: gateway,
          );

      if (!mounted) return;
      setState(() => _lastFunding = tx);

      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Wallet credited with ${DynovasFormatters.ngn(tx.amountNgn)} via $provider.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitOnlineFunding() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    await _recordPreviewDeposit(
      amountNgn: amount,
      title: 'Wallet Deposit (${_selectedGateway.title})',
      provider: _selectedGateway.title,
      gateway: _selectedGateway.code,
    );
  }

  Widget _buildBankLeading(VirtualBankAccount bank) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bank.accentColor.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(
          color: bank.accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Text(
        bank.shortCode,
        maxLines: 1,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: bank.accentColor,
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  Widget _buildGatewayLeading(FundingGateway gateway) {
    final IconData icon;
    switch (gateway) {
      case FundingGateway.monnify:
        icon = Icons.account_balance_rounded;
      case FundingGateway.paystack:
        icon = Icons.credit_card_rounded;
      case FundingGateway.manualTransfer:
        icon = Icons.receipt_long_rounded;
    }
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gateway.accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: gateway.accentColor, size: 20),
    );
  }

  String _formatAccountNumber(String raw) {
    if (raw.length != 10) return raw;
    return '${raw.substring(0, 4)} ${raw.substring(4, 7)} ${raw.substring(7)}';
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(demoWalletProvider);
    final virtualAccounts = wallet.effectiveVirtualAccounts;
    final VirtualBankAccount? selectedBank = virtualAccounts.isEmpty
        ? null
        : virtualAccounts.firstWhere(
            (b) => b.id == _selectedBankId,
            orElse: () => virtualAccounts.first,
          );
    final recentFunding = wallet.transactions
        .where((tx) => tx.category == TransactionCategory.funding)
        .take(4)
        .toList();

    final enteredAmount = int.tryParse(_amountController.text.trim()) ?? 0;
    final previewFee = _selectedGateway.previewFeeFor(enteredAmount);
    final netCredit = (enteredAmount - previewFee).clamp(0, 999999999);

    return Scaffold(
      appBar: AppBar(title: const Text('Fund Wallet')),
      body: SafeArea(
        child: ListView(
          controller: _scrollController,
          padding: context.pagePadding,
          children: [
            // Wallet Balance Hero Card
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(context.rs(18)),
              decoration: BoxDecoration(
                gradient: AppColors.walletGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Available Wallet Balance',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelMedium(
                                  context,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () => ref
                                  .read(demoWalletProvider.notifier)
                                  .toggleBalanceVisibility(),
                              borderRadius: BorderRadius.circular(99),
                              child: Icon(
                                wallet.balanceHidden
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                color: Colors.white70,
                                size: 17,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: context.rs(6)),
                        Text(
                          wallet.balanceHidden
                              ? '₦ ••••••'
                              : DynovasFormatters.ngn(wallet.balanceNgn),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headlineLarge(
                            context,
                            color: AppColors.pureWhite,
                          ),
                        ),
                        SizedBox(height: context.rs(8)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warmCaramel.withValues(
                              alpha: 0.22,
                            ),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: AppColors.warmCaramel.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Text(
                            'Instant Automated Funding',
                            style: AppTextStyles.badge(
                              context,
                              color: AppColors.warmCaramel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.rs(10)),
                  Container(
                    width: context.rs(52),
                    height: context.rs(52),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppColors.warmCaramel,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(14)),

            if (_lastFunding != null) ...[
              DemoModeBanner(
                isConfirmation: true,
                title: 'Wallet Funded (${_lastFunding!.reference})',
                message:
                    '+${DynovasFormatters.ngn(_lastFunding!.amountNgn)} credited via ${_lastFunding!.provider}.',
              ),
              SizedBox(height: context.rs(14)),
            ] else ...[
              const DemoModeBanner(
                title: 'Wallet Funding Preview',
                message: ApiConfig.demoBannerMessage,
              ),
              SizedBox(height: context.rs(14)),
            ],

            // 2-Tab Method Switcher (Bank Transfer | Card / Online)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _FundingTabButton(
                      key: const Key('funding_tab_transfer'),
                      label: 'Bank Transfer',
                      icon: Icons.account_balance_rounded,
                      selected: _activeTab == _FundingTab.bankTransfer,
                      onTap: () =>
                          setState(() => _activeTab = _FundingTab.bankTransfer),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _FundingTabButton(
                      key: const Key('funding_tab_online'),
                      label: 'Card / Online',
                      icon: Icons.credit_card_rounded,
                      selected: _activeTab == _FundingTab.onlineCheckout,
                      onTap: () => setState(
                        () => _activeTab = _FundingTab.onlineCheckout,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: context.rs(18)),

            if (_activeTab == _FundingTab.bankTransfer) ...[
              if (selectedBank == null)
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(18)),
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.warmCream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.warmBorder),
                          ),
                          child: const Icon(
                            Icons.account_balance_rounded,
                            color: AppColors.richMahogany,
                            size: 24,
                          ),
                        ),
                        SizedBox(height: context.rs(12)),
                        Text(
                          'Dedicated Virtual Accounts Not Active Yet',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.titleMedium(context),
                        ),
                        SizedBox(height: context.rs(6)),
                        Text(
                          'Your personal auto-credit bank account numbers will appear here automatically once live bank settlement (Monnify / Paystack) is enabled.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall(context),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Text(
                  '1. Select Dedicated Virtual Bank',
                  style: AppTextStyles.titleSmall(context),
                ),
                SizedBox(height: context.rs(10)),
                BottomSheetPickerField<VirtualBankAccount>(
                  key: const Key('virtual_bank_picker'),
                  value: selectedBank,
                  sheetTitle: 'Select Virtual Bank',
                  sheetSubtitle:
                      'Transfer to any of your dedicated accounts for instant wallet credit.',
                  options: virtualAccounts
                      .map(
                        (bank) => BottomSheetOption<VirtualBankAccount>(
                          value: bank,
                          title: bank.bankName,
                          subtitle: bank.feeNote,
                          badge: bank.badge,
                          leading: _buildBankLeading(bank),
                        ),
                      )
                      .toList(),
                  onChanged: (bank) =>
                      setState(() => _selectedBankId = bank.id),
                ),
                SizedBox(height: context.rs(16)),

                // Dedicated Account Card
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(context.rs(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildBankLeading(selectedBank),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedBank.bankName,
                                    style: AppTextStyles.titleMedium(context),
                                  ),
                                  Text(
                                    'Dedicated Virtual Account',
                                    style: AppTextStyles.labelSmall(context),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: context.rs(16)),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: context.rs(14),
                            vertical: context.rs(14),
                          ),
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
                                      'Account Number',
                                      style: AppTextStyles.labelSmall(context),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatAccountNumber(
                                        selectedBank.accountNumber,
                                      ),
                                      style: AppTextStyles.headlineMedium(
                                        context,
                                        color: AppColors.richMahogany,
                                      ).copyWith(letterSpacing: 1.0),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton.icon(
                                key: const Key('copy_virtual_account_btn'),
                                onPressed: () =>
                                    _copyAccountNumber(selectedBank),
                                style: FilledButton.styleFrom(
                                  minimumSize: Size(0, context.rs(40)),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.rs(12),
                                  ),
                                ),
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: const Text('Copy'),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: context.rs(12)),
                        _InfoKeyValueRow(
                          label: 'Account Name',
                          value: selectedBank.accountName,
                        ),
                        const Divider(height: 16, color: AppColors.warmBorder),
                        _InfoKeyValueRow(
                          label: 'Transfer Fee',
                          value: selectedBank.feeNote,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ] else ...[
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1. Payment Gateway',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    SizedBox(height: context.rs(10)),
                    BottomSheetPickerField<FundingGateway>(
                      key: const Key('funding_gateway_picker'),
                      value: _selectedGateway,
                      sheetTitle: 'Select Payment Gateway',
                      sheetSubtitle:
                          'Choose how you want to fund your Dynovas wallet.',
                      options: FundingGateway.values
                          .map(
                            (gw) => BottomSheetOption<FundingGateway>(
                              value: gw,
                              title: gw.title,
                              subtitle: '${gw.subtitle} • ${gw.feeLabel}',
                              badge: gw.badge,
                              leading: _buildGatewayLeading(gw),
                            ),
                          )
                          .toList(),
                      onChanged: (gw) => setState(() => _selectedGateway = gw),
                    ),
                    SizedBox(height: context.rs(18)),

                    Text(
                      '2. Deposit Amount (₦)',
                      style: AppTextStyles.titleSmall(context),
                    ),
                    SizedBox(height: context.rs(10)),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: MockData.fundingPresets.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: context.rs(10),
                        mainAxisSpacing: context.rs(10),
                        mainAxisExtent: context.rs(52),
                      ),
                      itemBuilder: (context, index) {
                        final preset = MockData.fundingPresets[index];
                        final active = _selectedPreset == preset;
                        return InkWell(
                          onTap: () => _selectPreset(preset),
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.richMahogany
                                  : AppColors.pureWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active
                                    ? AppColors.richMahogany
                                    : AppColors.warmBorder,
                                width: active ? 1.8 : 1,
                              ),
                            ),
                            child: Text(
                              DynovasFormatters.ngn(preset),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.price(
                                context,
                                baseSize: 13.5,
                                color: active
                                    ? AppColors.pureWhite
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: context.rs(14)),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      onChanged: (v) {
                        setState(() => _selectedPreset = int.tryParse(v) ?? 0);
                      },
                      validator: (v) {
                        final amount = int.tryParse(v ?? '');
                        if (amount == null || amount < 500) {
                          return 'Minimum deposit amount is ₦500';
                        }
                        if (amount > 500000) {
                          return 'Maximum deposit is ₦500,000';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Custom Deposit Amount (NGN)',
                        hintText: 'Enter amount (₦500 – ₦500,000)',
                        prefixText: '₦ ',
                        prefixStyle: AppTextStyles.titleMedium(
                          context,
                          color: AppColors.richMahogany,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(16)),

                    // Fee Breakdown Card
                    Card(
                      child: Padding(
                        padding: EdgeInsets.all(context.rs(14)),
                        child: Column(
                          children: [
                            _InfoKeyValueRow(
                              label: 'Deposit Amount',
                              value: DynovasFormatters.ngn(enteredAmount),
                            ),
                            const SizedBox(height: 8),
                            _InfoKeyValueRow(
                              label:
                                  'Gateway Fee (${_selectedGateway.feeLabel})',
                              value: DynovasFormatters.ngn(previewFee),
                            ),
                            const Divider(
                              height: 18,
                              color: AppColors.warmBorder,
                            ),
                            _InfoKeyValueRow(
                              label: 'Net Wallet Credit',
                              value: DynovasFormatters.ngn(netCredit),
                              highlight: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: context.rs(16)),

                    FilledButton.icon(
                      key: const Key('submit_online_funding_btn'),
                      onPressed: _submitOnlineFunding,
                      icon: const Icon(Icons.add_card_rounded, size: 20),
                      label: Text(
                        enteredAmount > 0
                            ? 'Fund Wallet (${DynovasFormatters.ngn(enteredAmount)})'
                            : 'Fund Wallet',
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: context.rs(24)),

            // Recent Deposits Section
            Text('Recent Deposits', style: AppTextStyles.titleLarge(context)),
            SizedBox(height: context.rs(8)),
            if (recentFunding.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: context.rs(12)),
                child: Text(
                  'No deposits recorded yet.',
                  style: AppTextStyles.bodySmall(context),
                ),
              )
            else
              Column(
                children: recentFunding
                    .map(
                      (tx) => TransactionListTile(
                        transaction: tx,
                        onTap: () => showTransactionReceiptSheet(context, tx),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _FundingTabButton extends StatelessWidget {
  const _FundingTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          vertical: context.rs(11),
          horizontal: context.rs(10),
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.richMahogany : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? AppColors.pureWhite : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLarge(
                  context,
                  color: selected ? AppColors.pureWhite : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoKeyValueRow extends StatelessWidget {
  const _InfoKeyValueRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: highlight
                ? AppTextStyles.titleSmall(context)
                : AppTextStyles.bodySmall(context),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: highlight
                ? AppTextStyles.price(
                    context,
                    baseSize: 16,
                    color: AppColors.richMahogany,
                  )
                : AppTextStyles.labelLarge(
                    context,
                    color: AppColors.textPrimary,
                  ),
          ),
        ),
      ],
    );
  }
}
