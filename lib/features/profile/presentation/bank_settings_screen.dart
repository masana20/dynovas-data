import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../shared/widgets/bottom_sheet_picker.dart';
import '../../../shared/widgets/transaction_pin_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/demo_wallet_provider.dart';

class BankSettingsScreen extends ConsumerStatefulWidget {
  const BankSettingsScreen({super.key});

  @override
  ConsumerState<BankSettingsScreen> createState() => _BankSettingsScreenState();
}

class _BankSettingsScreenState extends ConsumerState<BankSettingsScreen> {
  final _acctCtrl = TextEditingController();
  String _selectedPayoutBank = 'OPay';
  String? _savedBankAccount;
  bool _saving = false;

  static const Map<String, String> _nigerianBanks = {
    'OPay': '999992',
    'Moniepoint MFB': '50515',
    'PalmPay': '999991',
    'GTBank': '058',
    'Access Bank': '044',
    'Zenith Bank': '057',
    'First Bank': '011',
    'UBA': '033',
    'Kuda Bank': '50211',
    'Fidelity Bank': '070',
    'Sterling Bank': '232',
    'Wema Bank': '035',
  };

  @override
  void dispose() {
    _acctCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePayoutBank() async {
    final num = _acctCtrl.text.trim();
    if (num.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 10-digit Nigerian account number.'),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();

    final api = ref.read(apiClientProvider);
    if (!api.useMockMode) {
      final cred = await showTransactionAuthSheet(
        context: context,
        ref: ref,
        title: 'Save Settlement Bank',
        recipient: '$_selectedPayoutBank • $num',
        amountNgn: 0,
      );
      if (cred == null || !mounted) return;
      if (cred.pin == null || cred.pin!.length != 4) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enter your 4-digit Transaction PIN to update settlement bank details.',
            ),
          ),
        );
        return;
      }

      setState(() => _saving = true);
      try {
        final userName =
            ref.read(authProvider).user?.fullName ?? 'Dynovas Account Holder';
        await api.patch(
          '/users/me/bank-settings',
          body: {
            'bankCode': _nigerianBanks[_selectedPayoutBank] ?? '000',
            'bankName': _selectedPayoutBank,
            'accountNumber': num,
            'accountName': userName,
            'transactionPin': cred.pin,
          },
        );
        if (!mounted) return;
        setState(() => _savedBankAccount = '$_selectedPayoutBank • $num');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Settlement bank saved ($_selectedPayoutBank • $num).',
            ),
          ),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }

    setState(() => _savedBankAccount = '$_selectedPayoutBank • $num');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Settlement bank saved ($_selectedPayoutBank • $num).'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final virtualAccounts = ref
        .watch(demoWalletProvider)
        .effectiveVirtualAccounts;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Bank Settings')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(14),
            context.rs(16),
            context.rs(28),
          ),
          children: [
            Text(
              'Dedicated Funding Accounts',
              style: AppTextStyles.titleLarge(context),
            ),
            const SizedBox(height: 4),
            Text(
              'Transfer to any of these virtual accounts to credit your Dynovas wallet automatically.',
              style: AppTextStyles.bodySmall(context),
            ),
            SizedBox(height: context.rs(12)),
            if (virtualAccounts.isEmpty)
              Container(
                margin: EdgeInsets.only(bottom: context.rs(10)),
                padding: EdgeInsets.all(context.rs(14)),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.account_balance_outlined,
                      color: AppColors.richMahogany,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No dedicated virtual accounts assigned yet. Your personal funding accounts will appear here once bank settlement is enabled.',
                        style: AppTextStyles.bodySmall(context),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...virtualAccounts.map((va) {
                return Container(
                  margin: EdgeInsets.only(bottom: context.rs(10)),
                  padding: EdgeInsets.all(context.rs(14)),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.warmBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              va.bankName,
                              style: AppTextStyles.titleSmall(context),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              va.accountNumber,
                              style: AppTextStyles.price(
                                context,
                                baseSize: 15,
                                color: AppColors.ctaCopper,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              va.accountName,
                              style: AppTextStyles.labelSmall(context),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy account number',
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: va.accountNumber),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Copied ${va.bankName} (${va.accountNumber}).',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 19,
                          color: AppColors.ctaCopper,
                        ),
                      ),
                    ],
                  ),
                );
              }),

            SizedBox(height: context.rs(20)),
            Text(
              'Settlement / Withdrawal Bank',
              style: AppTextStyles.titleLarge(context),
            ),
            const SizedBox(height: 4),
            Text(
              'Save a bank account for future refunds or withdrawals.',
              style: AppTextStyles.bodySmall(context),
            ),
            if (_savedBankAccount != null) ...[
              SizedBox(height: context.rs(10)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.success,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Saved: $_savedBankAccount',
                        style: AppTextStyles.labelMedium(
                          context,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: context.rs(12)),
            BottomSheetPickerField<String>(
              value: _selectedPayoutBank,
              sheetTitle: 'Select Bank',
              sheetSubtitle: 'Choose your Nigerian bank.',
              prefixIcon: Icons.account_balance_outlined,
              enableSearch: true,
              searchHint: 'Search bank (e.g. OPay, GTBank)...',
              options: _nigerianBanks.keys
                  .map((b) => BottomSheetOption<String>(value: b, title: b))
                  .toList(),
              onChanged: (b) => setState(() => _selectedPayoutBank = b),
            ),
            SizedBox(height: context.rs(12)),
            TextField(
              controller: _acctCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                labelText: '10-Digit Account Number',
                hintText: 'e.g. 0123456789',
                prefixIcon: Icon(
                  Icons.numbers_rounded,
                  color: AppColors.ctaCopper,
                ),
              ),
            ),
            SizedBox(height: context.rs(16)),
            FilledButton(
              onPressed: _saving ? null : _savePayoutBank,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ctaCopper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(_saving ? 'Saving...' : 'Save Bank Details'),
            ),
          ],
        ),
      ),
    );
  }
}
