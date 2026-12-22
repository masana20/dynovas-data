import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../shared/widgets/bottom_sheet_picker.dart';

class BankSettingsScreen extends StatefulWidget {
  const BankSettingsScreen({super.key});

  @override
  State<BankSettingsScreen> createState() => _BankSettingsScreenState();
}

class _BankSettingsScreenState extends State<BankSettingsScreen> {
  final _acctCtrl = TextEditingController();
  String _selectedPayoutBank = 'OPay';
  String? _savedBankAccount;

  static const List<String> _nigerianBanks = [
    'OPay',
    'Moniepoint MFB',
    'PalmPay',
    'GTBank',
    'Access Bank',
    'Zenith Bank',
    'First Bank',
    'UBA',
    'Kuda Bank',
    'Fidelity Bank',
    'Sterling Bank',
    'Wema Bank',
  ];

  @override
  void dispose() {
    _acctCtrl.dispose();
    super.dispose();
  }

  void _savePayoutBank() {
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
    setState(() => _savedBankAccount = '$_selectedPayoutBank • $num');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved settlement account ($_selectedPayoutBank • $num) in preview mode.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            ...MockData.virtualAccounts.map((va) {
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
              options: _nigerianBanks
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
              onPressed: _savePayoutBank,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ctaCopper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Save Bank Details'),
            ),
          ],
        ),
      ),
    );
  }
}
