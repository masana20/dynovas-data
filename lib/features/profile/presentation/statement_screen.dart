import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../history/presentation/history_screen.dart';
import '../../home/providers/demo_wallet_provider.dart';

class StatementScreen extends ConsumerStatefulWidget {
  const StatementScreen({super.key});

  @override
  ConsumerState<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends ConsumerState<StatementScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  bool _loading = false;
  List<DemoTransaction>? _generatedRows;

  final _dateFmt = DateFormat('dd MMM yyyy');

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_startDate ?? now.subtract(const Duration(days: 30)))
        : (_endDate ?? now);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _submitStatement() async {
    if (_loading) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both a start date and an end date.'),
        ),
      );
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End date must be on or after the start date.'),
        ),
      );
      return;
    }

    final api = ref.read(apiClientProvider);
    if (!api.useMockMode) {
      setState(() => _loading = true);
      try {
        final isoFmt = DateFormat('yyyy-MM-dd');
        final res = await api.get(
          '/wallet/statement',
          query: {
            'from': isoFmt.format(_startDate!),
            'to': isoFmt.format(_endDate!),
          },
        );
        final data = res['data'] as Map<String, dynamic>;
        final rawEntries = data['entries'];
        final rows = <DemoTransaction>[];
        if (rawEntries is List) {
          for (final item in rawEntries) {
            if (item is Map<String, dynamic>) {
              final isCredit = item['direction'] == 'credit';
              final amtRaw = item['amountNgn'];
              rows.add(
                DemoTransaction(
                  id: (item['transactionId'] ?? item['id'] ?? '').toString(),
                  title: (item['narration'] ?? 'Ledger Entry').toString(),
                  recipient: isCredit ? 'Credit' : 'Debit',
                  provider: isCredit ? 'Wallet Credit' : 'Wallet Debit',
                  amountNgn: amtRaw is num ? amtRaw.round() : 0,
                  category: isCredit
                      ? TransactionCategory.funding
                      : TransactionCategory.data,
                  timestamp:
                      DateTime.tryParse(
                        item['createdAt']?.toString() ?? '',
                      )?.toLocal() ??
                      DateTime.now(),
                  status: 'Successful',
                  reference: (item['reference'] ?? '').toString(),
                ),
              );
            }
          }
        }
        if (!mounted) return;
        setState(() => _generatedRows = rows);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Statement loaded (${rows.length} ledger entr${rows.length == 1 ? 'y' : 'ies'}).',
            ),
          ),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      return;
    }

    final start = DateTime(
      _startDate!.year,
      _startDate!.month,
      _startDate!.day,
    );
    final end = DateTime(
      _endDate!.year,
      _endDate!.month,
      _endDate!.day,
      23,
      59,
      59,
    );

    final matches = ref
        .read(demoWalletProvider)
        .transactions
        .where(
          (tx) => !tx.timestamp.isBefore(start) && !tx.timestamp.isAfter(end),
        )
        .toList();

    setState(() => _generatedRows = matches);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Statement generated (${matches.length} transaction${matches.length == 1 ? '' : 's'} found).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      appBar: AppBar(title: const Text('Statement of Account')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            context.rs(16),
            context.rs(16),
            context.rs(16),
            context.rs(28),
          ),
          children: [
            Text(
              'Specify start and end date',
              style: AppTextStyles.bodyMedium(
                context,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: context.rs(12)),
            Row(
              children: [
                Expanded(
                  child: _DateFieldBox(
                    placeholder: 'Start date',
                    valueText: _startDate == null
                        ? null
                        : _dateFmt.format(_startDate!),
                    onTap: () => _pickDate(isStart: true),
                  ),
                ),
                SizedBox(width: context.rs(12)),
                Expanded(
                  child: _DateFieldBox(
                    placeholder: 'End date',
                    valueText: _endDate == null
                        ? null
                        : _dateFmt.format(_endDate!),
                    onTap: () => _pickDate(isStart: false),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.rs(20)),
            FilledButton(
              onPressed: _loading ? null : _submitStatement,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ctaCopper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(_loading ? 'Loading...' : 'Submit'),
            ),

            if (_generatedRows != null) ...[
              SizedBox(height: context.rs(24)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Statement (${_generatedRows!.length})',
                    style: AppTextStyles.titleLarge(context),
                  ),
                  if (_generatedRows!.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        final summary = _generatedRows!
                            .map(
                              (t) =>
                                  '${t.reference} | ${t.title} | ${DynovasFormatters.ngn(t.amountNgn)} | ${t.status}',
                            )
                            .join('\n');
                        Clipboard.setData(ClipboardData(text: summary));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Statement summary copied.'),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: AppColors.ctaCopper,
                      ),
                      label: Text(
                        'Copy',
                        style: AppTextStyles.labelMedium(
                          context,
                          color: AppColors.ctaCopper,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: context.rs(8)),
              if (_generatedRows!.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: context.rs(16)),
                  child: Text(
                    'No transactions found between ${_dateFmt.format(_startDate!)} and ${_dateFmt.format(_endDate!)}.',
                    style: AppTextStyles.bodySmall(context),
                  ),
                )
              else
                ..._generatedRows!.map(
                  (tx) => TransactionListTile(
                    transaction: tx,
                    onTap: () => showTransactionReceiptSheet(context, tx),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateFieldBox extends StatelessWidget {
  const _DateFieldBox({
    required this.placeholder,
    required this.valueText,
    required this.onTap,
  });

  final String placeholder;
  final String? valueText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pureWhite,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.rs(12),
            vertical: context.rs(13),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD1D5DB)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  valueText ?? placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: valueText != null
                      ? AppTextStyles.bodyMedium(
                          context,
                          color: AppColors.textPrimary,
                        )
                      : AppTextStyles.bodyMedium(
                          context,
                          color: AppColors.textMuted,
                        ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
