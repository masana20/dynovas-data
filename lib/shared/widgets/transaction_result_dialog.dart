import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/data/mock_data.dart';
import '../../core/utils/app_colors.dart';
import '../../core/utils/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import 'receipt_export_service.dart';

/// Displays a sleek non-dismissible processing indicator dialog while a purchase
/// API call runs (after Fingerprint/Face ID or PIN authorization), and closes it
/// automatically once the backend responds or throws.
Future<T> runWithProcessingDialog<T>(
  BuildContext context, {
  String title = 'Processing Transaction...',
  String subtitle =
      'Connecting to the network provider. Please wait — do not close the app.',
  required Future<T> Function() task,
}) async {
  var dialogOpen = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (dialogCtx) {
      return PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: AppColors.pureWhite,
          insetPadding: const EdgeInsets.symmetric(horizontal: 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: AppColors.softCopperTint,
                      shape: BoxShape.circle,
                    ),
                    child: const CircularProgressIndicator(
                      strokeWidth: 3.2,
                      color: AppColors.burntCopper,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.titleMedium(
                      dialogCtx,
                      color: AppColors.deepEspresso,
                    ).copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall(
                      dialogCtx,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  ).whenComplete(() {
    dialogOpen = false;
  });

  try {
    return await task();
  } finally {
    if (dialogOpen && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

class _TxStatusMeta {
  const _TxStatusMeta({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.badgeLabel,
    required this.dialogTitle,
    required this.defaultSubtitle,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String badgeLabel;
  final String dialogTitle;
  final String defaultSubtitle;
}

_TxStatusMeta _statusMetaFor(String normalizedStatus) {
  switch (normalizedStatus) {
    case 'pending':
      return const _TxStatusMeta(
        icon: Icons.schedule_rounded,
        color: AppColors.warning,
        bgColor: AppColors.warningBg,
        badgeLabel: 'Processing / Pending',
        dialogTitle: 'Transaction Processing',
        defaultSubtitle:
            'Your order is being processed by the network provider. It will update automatically or refund if unsuccessful.',
      );
    case 'refunded':
      return const _TxStatusMeta(
        icon: Icons.replay_rounded,
        color: Color(0xFF2563EB),
        bgColor: Color(0xFFEFF6FF),
        badgeLabel: 'Refunded to Wallet',
        dialogTitle: 'Order Failed & Refunded',
        defaultSubtitle:
            'The upstream provider could not complete this order, so your wallet was refunded automatically.',
      );
    case 'failed':
      return const _TxStatusMeta(
        icon: Icons.cancel_rounded,
        color: AppColors.error,
        bgColor: AppColors.errorBg,
        badgeLabel: 'Failed',
        dialogTitle: 'Transaction Failed',
        defaultSubtitle:
            'We could not complete your transaction. Please check details and try again.',
      );
    default:
      return const _TxStatusMeta(
        icon: Icons.check_circle_rounded,
        color: AppColors.success,
        bgColor: AppColors.successBg,
        badgeLabel: 'Successful',
        dialogTitle: 'Transaction Successful',
        defaultSubtitle: 'Your order has been completed instantly.',
      );
  }
}

Color txStatusColor(String status) {
  final raw = status.trim().toLowerCase();
  if (raw.contains('refund')) return const Color(0xFF2563EB);
  if (raw.contains('pend') || raw.contains('process')) return AppColors.warning;
  if (raw.contains('fail') || raw.contains('error')) return AppColors.error;
  return AppColors.success;
}

Color txStatusBgColor(String status) {
  final raw = status.trim().toLowerCase();
  if (raw.contains('refund')) return const Color(0xFFEFF6FF);
  if (raw.contains('pend') || raw.contains('process')) {
    return AppColors.warningBg;
  }
  if (raw.contains('fail') || raw.contains('error')) return AppColors.errorBg;
  return AppColors.successBg;
}

List<String> _extractExamPins(DemoTransaction tx) {
  final raw = tx.meta['pins'];
  if (raw is! List) return const [];
  final result = <String>[];
  for (final item in raw) {
    if (item is Map) {
      final pin = (item['pin'] ?? '').toString().trim();
      final serial = (item['serial'] ?? '').toString().trim();
      if (pin.isNotEmpty) {
        result.add(serial.isNotEmpty ? '$pin  (S/N: $serial)' : pin);
      }
    } else if (item != null) {
      final text = item.toString().trim();
      if (text.isNotEmpty) result.add(text);
    }
  }
  return result;
}

String? _extractToken(DemoTransaction tx, {String? fallbackToken}) {
  final metaToken = tx.meta['token']?.toString().trim();
  if (metaToken != null && metaToken.isNotEmpty) return metaToken;
  final fallback = fallbackToken?.trim();
  if (fallback != null && fallback.isNotEmpty) return fallback;
  return null;
}

String _buildReceiptCopyText(
  DemoTransaction tx, {
  String? token,
  List<String> pins = const [],
  ReceiptDisplayOptions options = const ReceiptDisplayOptions(),
}) {
  final displayedAmount = options.displayedAmountNgn(tx);
  final volume = extractDataVolume(tx);
  final validity = extractDataValidity(tx);
  final deliveryMessage = extractDeliveryMessage(tx);
  final header = options.cleanShopName != null
      ? '${options.cleanShopName!.toUpperCase()} — CUSTOMER RECEIPT'
      : (options.isShopReceipt
            ? 'DYNOVAS DATA — CUSTOMER DELIVERY RECEIPT'
            : 'DYNOVAS DATA — TRANSACTION RECEIPT');

  final lines = <String>[
    header,
    '----------------------------------',
    'Status: ${tx.status}',
    'Service: ${tx.title}',
    if (volume != null) 'Data Plan: $volume',
    if (validity != null) 'Validity: $validity',
    'Provider: ${tx.provider}',
    if (tx.recipient.isNotEmpty) 'Recipient: ${tx.recipient}',
    if (displayedAmount != null)
      'Amount: ${options.isShopReceipt ? '' : (tx.isCreditTx ? '+' : '-')}${DynovasFormatters.ngn(displayedAmount)}',
    if (options.showBalanceAfter && tx.balanceAfterNgn != null)
      'Balance After: ${DynovasFormatters.ngn(tx.balanceAfterNgn!)}',
    'Reference: ${tx.reference}',
    'Date: ${DynovasFormatters.fullDate(tx.timestamp)}',
    if (deliveryMessage != null && tx.normalizedStatus == 'successful')
      'Delivery Proof: $deliveryMessage',
    if (token != null && token.isNotEmpty) 'Token: $token',
    if (pins.isNotEmpty) 'PIN(s): ${pins.join(' | ')}',
    '----------------------------------',
    'https://dynovasdata.com',
  ];
  return lines.join('\n');
}

/// Shows an instant Transaction Status Alert Dialog (Success / Pending / Refunded / Failed)
/// right after a purchase finishes, with 1-tap access to the full Digital Receipt.
Future<void> showTransactionResultDialog(
  BuildContext context, {
  required DemoTransaction transaction,
  String? fallbackToken,
  List<String> fallbackPins = const [],
}) async {
  final meta = _statusMetaFor(transaction.normalizedStatus);
  final token = _extractToken(transaction, fallbackToken: fallbackToken);
  final extractedPins = _extractExamPins(transaction);
  final pins = extractedPins.isNotEmpty ? extractedPins : fallbackPins;

  final openReceipt = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (dialogCtx) {
      return Dialog(
        backgroundColor: AppColors.pureWhite,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Status Icon Badge
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: meta.bgColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: meta.color.withValues(alpha: 0.22),
                              width: 2,
                            ),
                          ),
                          child: Icon(meta.icon, color: meta.color, size: 30),
                        ),
                        const SizedBox(height: 10),
                        // Status Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: meta.bgColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            meta.badgeLabel,
                            style: AppTextStyles.labelSmall(
                              dialogCtx,
                              color: meta.color,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          meta.dialogTitle,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headlineSmall(
                            dialogCtx,
                            color: AppColors.deepEspresso,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${transaction.isCreditTx ? '+' : '-'}${DynovasFormatters.ngn(transaction.amountNgn)}',
                          style:
                              AppTextStyles.headlineMedium(
                                dialogCtx,
                                color: AppColors.deepEspresso,
                              ).copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          transaction.failureReason != null &&
                                  transaction.failureReason!.trim().isNotEmpty
                              ? transaction.failureReason!.trim()
                              : meta.defaultSubtitle,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall(
                            dialogCtx,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Copyable Token Highlight (Prepaid Electricity)
                        if (token != null) ...[
                          _HighlightCopyBox(
                            label: 'METER TOKEN / e-PIN',
                            value: token,
                            onCopied: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Token copied to clipboard.'),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                        ],

                        // Copyable Exam PIN(s) Highlight
                        if (pins.isNotEmpty) ...[
                          _HighlightCopyBox(
                            label: pins.length == 1
                                ? 'EXAM e-PIN'
                                : 'EXAM e-PINs',
                            value: pins.join('\n'),
                            onCopied: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Exam PIN(s) copied.'),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                        ],

                        // Compact Summary Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.warmBorder),
                          ),
                          child: Column(
                            children: [
                              _SummaryRow(
                                label: 'Service',
                                value: transaction.title,
                              ),
                              if (transaction.recipient.isNotEmpty)
                                _SummaryRow(
                                  label: 'Recipient',
                                  value: transaction.recipient,
                                ),
                              _SummaryRow(
                                label: 'Reference',
                                value: transaction.reference,
                              ),
                              if (transaction.balanceAfterNgn != null)
                                _SummaryRow(
                                  label: 'Wallet Balance',
                                  value: DynovasFormatters.ngn(
                                    transaction.balanceAfterNgn!,
                                  ),
                                  isLast: true,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Sticky Bottom Actions (always visible even on compact screens)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(dialogCtx).pop(true),
                        icon: const Icon(Icons.receipt_long_rounded, size: 17),
                        label: const Text('Receipt'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(false),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.burntCopper,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Done'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  if (openReceipt == true && context.mounted) {
    showBrandedTransactionReceiptSheet(
      context,
      transaction,
      fallbackToken: fallbackToken,
      fallbackPins: fallbackPins,
    );
  }
}

/// Shows a crisp Failed / Error Alert Dialog when a transaction fails before
/// returning a receipt (e.g., Insufficient Wallet Balance, Wrong PIN, Network Error).
Future<void> showTransactionErrorDialog(
  BuildContext context, {
  required String message,
  String title = 'Transaction Failed',
  String primaryLabel = 'Try Again',
}) async {
  final cleanMsg = message.trim().isEmpty
      ? 'Unable to complete this transaction right now. Please try again.'
      : message.trim();
  final lower = cleanMsg.toLowerCase();
  final resolvedTitle = lower.contains('insufficient')
      ? 'Insufficient Wallet Balance'
      : lower.contains('pin')
      ? 'Invalid Transaction PIN'
      : title;

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogCtx) {
      return Dialog(
        backgroundColor: AppColors.pureWhite,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.25),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Failed',
                    style: AppTextStyles.labelSmall(
                      dialogCtx,
                      color: AppColors.error,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  resolvedTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headlineSmall(
                    dialogCtx,
                    color: AppColors.deepEspresso,
                  ).copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  cleanMsg,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium(
                    dialogCtx,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.burntCopper,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(primaryLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Branded live Digital Transaction Receipt bottom sheet — status-aware colors,
/// Dynovas logo header, copyable Electricity Token / Exam PINs, Share Image (PNG),
/// Share PDF, and Copy Receipt.
void showBrandedTransactionReceiptSheet(
  BuildContext context,
  DemoTransaction tx, {
  String? fallbackToken,
  List<String> fallbackPins = const [],
}) {
  final token = _extractToken(tx, fallbackToken: fallbackToken);
  final extractedPins = _extractExamPins(tx);
  final pins = extractedPins.isNotEmpty ? extractedPins : fallbackPins;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      return _BrandedReceiptSheet(
        hostContext: context,
        tx: tx,
        token: token,
        pins: pins,
      );
    },
  );
}

class _BrandedReceiptSheet extends StatefulWidget {
  const _BrandedReceiptSheet({
    required this.hostContext,
    required this.tx,
    this.token,
    this.pins = const [],
  });

  final BuildContext hostContext;
  final DemoTransaction tx;
  final String? token;
  final List<String> pins;

  @override
  State<_BrandedReceiptSheet> createState() => _BrandedReceiptSheetState();
}

class _BrandedReceiptSheetState extends State<_BrandedReceiptSheet> {
  final GlobalKey _receiptBoundaryKey = GlobalKey();
  final TextEditingController _customPriceCtrl = TextEditingController();
  final TextEditingController _shopNameCtrl = TextEditingController();
  bool _isShopReceipt = false;
  ReceiptPriceDisplay _priceDisplay = ReceiptPriceDisplay.hidePrice;
  bool _exportingImage = false;
  bool _exportingPdf = false;

  @override
  void dispose() {
    _customPriceCtrl.dispose();
    _shopNameCtrl.dispose();
    super.dispose();
  }

  ReceiptDisplayOptions get _options {
    final parsedCustom = int.tryParse(
      _customPriceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    return ReceiptDisplayOptions(
      isShopReceipt: _isShopReceipt,
      priceDisplay: _isShopReceipt
          ? _priceDisplay
          : ReceiptPriceDisplay.showOriginal,
      customPriceNgn: parsedCustom,
      shopName: _isShopReceipt ? _shopNameCtrl.text : null,
    );
  }

  void _showSnack(String msg) {
    final targetCtx = widget.hostContext.mounted ? widget.hostContext : context;
    if (!targetCtx.mounted) return;
    ScaffoldMessenger.of(targetCtx).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _handleShareImage() async {
    if (_exportingImage || _exportingPdf) return;
    setState(() => _exportingImage = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final ok = await shareReceiptAsImage(
        context,
        boundaryKey: _receiptBoundaryKey,
        transaction: widget.tx,
        summaryText: _buildReceiptCopyText(
          widget.tx,
          token: widget.token,
          pins: widget.pins,
          options: _options,
        ),
      );
      if (!ok) {
        _showSnack('Unable to capture receipt image. Please try again.');
      }
    } catch (_) {
      _showSnack('Could not share receipt image right now.');
    } finally {
      if (mounted) setState(() => _exportingImage = false);
    }
  }

  Future<void> _handleSharePdf() async {
    if (_exportingImage || _exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final ok = await shareReceiptAsPdf(
        context,
        transaction: widget.tx,
        token: widget.token,
        pins: widget.pins,
        options: _options,
      );
      if (!ok) {
        _showSnack('Unable to generate PDF receipt. Please try again.');
      }
    } catch (_) {
      _showSnack('Could not share PDF receipt right now.');
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final token = widget.token;
    final pins = widget.pins;
    final meta = _statusMetaFor(tx.normalizedStatus);
    final options = _options;
    final displayedAmount = options.displayedAmountNgn(tx);
    final volume = extractDataVolume(tx);
    final validity = extractDataValidity(tx);
    final planType = extractPlanType(tx);
    final deliveryMessage = extractDeliveryMessage(tx);
    final shopName = options.cleanShopName;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          2,
          16,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Receipt Mode Switcher (Personal vs Customer/Shop — NOT included in PNG export)
            if (!tx.isCreditTx) ...[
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
                      child: _ModeTabButton(
                        label: 'Personal Receipt',
                        icon: Icons.person_outline_rounded,
                        active: !_isShopReceipt,
                        onTap: () => setState(() => _isShopReceipt = false),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _ModeTabButton(
                        label: 'Customer / Shop',
                        icon: Icons.storefront_rounded,
                        active: _isShopReceipt,
                        onTap: () => setState(() => _isShopReceipt = true),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isShopReceipt) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.softCopperTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.warmCaramel.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shop Receipt Mode — wallet balance is hidden automatically',
                        style: AppTextStyles.labelSmall(
                          context,
                          color: AppColors.burntCopper,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _PriceOptionChip(
                            label: 'Hide Price',
                            selected:
                                _priceDisplay == ReceiptPriceDisplay.hidePrice,
                            onTap: () => setState(
                              () =>
                                  _priceDisplay = ReceiptPriceDisplay.hidePrice,
                            ),
                          ),
                          _PriceOptionChip(
                            label: 'Custom Price',
                            selected:
                                _priceDisplay ==
                                ReceiptPriceDisplay.customPrice,
                            onTap: () => setState(
                              () => _priceDisplay =
                                  ReceiptPriceDisplay.customPrice,
                            ),
                          ),
                          _PriceOptionChip(
                            label: 'Original Price',
                            selected:
                                _priceDisplay ==
                                ReceiptPriceDisplay.showOriginal,
                            onTap: () => setState(
                              () => _priceDisplay =
                                  ReceiptPriceDisplay.showOriginal,
                            ),
                          ),
                        ],
                      ),
                      if (_priceDisplay == ReceiptPriceDisplay.customPrice) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: _customPriceCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: AppColors.pureWhite,
                            prefixText: '₦ ',
                            hintText: 'Enter your selling price (e.g. 600)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.warmBorder,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      TextField(
                        controller: _shopNameCtrl,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.pureWhite,
                          hintText: 'Shop / Vendor Name (optional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.warmBorder,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],

            // Capturable Branded Receipt Card (exported cleanly as 3x HD PNG)
            RepaintBoundary(
              key: _receiptBoundaryKey,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.warmBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Branded Top Accent Bar
                    Container(
                      height: 6,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.deepEspresso,
                            AppColors.burntCopper,
                            AppColors.warmCaramel,
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Branded Logo / Shop Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: shopName != null
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            shopName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                AppTextStyles.titleMedium(
                                                  context,
                                                  color: AppColors.deepEspresso,
                                                ).copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          Text(
                                            'Powered by Dynovas Data',
                                            style: AppTextStyles.labelSmall(
                                              context,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Align(
                                        alignment: Alignment.centerLeft,
                                        child: Image.asset(
                                          'assets/images/dynovas_data_logo_compact.png',
                                          height: 28,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) => Text(
                                            'Dynovas Data',
                                            style:
                                                AppTextStyles.titleMedium(
                                                  context,
                                                  color: AppColors.burntCopper,
                                                ).copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: meta.bgColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      meta.icon,
                                      size: 14,
                                      color: meta.color,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _isShopReceipt &&
                                              tx.normalizedStatus ==
                                                  'successful'
                                          ? 'Delivered'
                                          : meta.badgeLabel,
                                      style: AppTextStyles.labelSmall(
                                        context,
                                        color: meta.color,
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Center Status Hero
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: meta.bgColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(meta.icon, color: meta.color, size: 30),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _isShopReceipt
                                ? 'Customer Delivery Receipt'
                                : 'Transaction Receipt',
                            style: AppTextStyles.labelMedium(
                              context,
                              color: AppColors.textSecondary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          if (displayedAmount != null)
                            Text(
                              '${_isShopReceipt ? '' : (tx.isCreditTx ? '+' : '-')}${DynovasFormatters.ngn(displayedAmount)}',
                              style:
                                  AppTextStyles.headlineMedium(
                                    context,
                                    color: AppColors.deepEspresso,
                                  ).copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            )
                          else
                            Text(
                              volume != null
                                  ? '$volume ${tx.provider} Data'
                                  : tx.title,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.headlineSmall(
                                context,
                                color: AppColors.deepEspresso,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            displayedAmount == null && validity != null
                                ? '${tx.title} • Valid $validity'
                                : tx.title,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium(
                              context,
                              color: AppColors.textSecondary,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 14),

                          // Real Network Delivery Confirmation Proof
                          if (deliveryMessage != null &&
                              tx.normalizedStatus == 'successful') ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.successBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.success.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'NETWORK DELIVERY CONFIRMATION',
                                    style:
                                        AppTextStyles.labelSmall(
                                          context,
                                          color: AppColors.success,
                                        ).copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.5,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    deliveryMessage,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.bodySmall(
                                      context,
                                      color: AppColors.deepEspresso,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Failure / Refund Note
                          if (tx.failureReason != null &&
                              tx.failureReason!.trim().isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: meta.bgColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: meta.color.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                tx.failureReason!.trim(),
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall(
                                  context,
                                  color: meta.color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Electricity Token Copy Card
                          if (token != null) ...[
                            _HighlightCopyBox(
                              label: 'ELECTRICITY TOKEN / e-PIN',
                              value: token,
                              onCopied: () =>
                                  _showSnack('Token copied to clipboard.'),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Exam PINs Copy Card
                          if (pins.isNotEmpty) ...[
                            _HighlightCopyBox(
                              label: pins.length == 1
                                  ? 'GENERATED EXAM PIN'
                                  : 'GENERATED EXAM PINs',
                              value: pins.join('\n'),
                              onCopied: () => _showSnack('Exam PIN(s) copied.'),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Receipt Details Box
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.warmCream,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.warmBorder),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(label: 'Service', value: tx.title),
                                if (volume != null)
                                  _SummaryRow(
                                    label: 'Data Bundle',
                                    value: planType != null
                                        ? '$volume ($planType)'
                                        : volume,
                                  ),
                                if (validity != null)
                                  _SummaryRow(
                                    label: 'Validity',
                                    value: validity,
                                  ),
                                _SummaryRow(
                                  label: 'Provider',
                                  value: tx.provider,
                                ),
                                if (tx.recipient.isNotEmpty)
                                  _SummaryRow(
                                    label: 'Recipient',
                                    value: tx.recipient,
                                  ),
                                if (displayedAmount != null)
                                  _SummaryRow(
                                    label: 'Amount',
                                    value: DynovasFormatters.ngn(
                                      displayedAmount,
                                    ),
                                  ),
                                if (options.showBalanceAfter &&
                                    tx.balanceAfterNgn != null)
                                  _SummaryRow(
                                    label: 'Balance After',
                                    value: DynovasFormatters.ngn(
                                      tx.balanceAfterNgn!,
                                    ),
                                  ),
                                _SummaryRow(
                                  label: 'Reference',
                                  value: tx.reference,
                                ),
                                _SummaryRow(
                                  label: 'Date & Time',
                                  value: DynovasFormatters.fullDate(
                                    tx.timestamp,
                                  ),
                                  isLast: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            shopName != null
                                ? '$shopName • Powered by Dynovas Data • dynovasdata.com'
                                : 'Dynovas Integrated Limited • Instant Digital Receipt • dynovasdata.com',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.labelSmall(
                              context,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Primary Export Actions: Share Image (PNG) + Share PDF
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (_exportingImage || _exportingPdf)
                        ? null
                        : _handleShareImage,
                    icon: _exportingImage
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.pureWhite,
                            ),
                          )
                        : const Icon(Icons.image_rounded, size: 18),
                    label: Text(
                      _exportingImage ? 'Creating...' : 'Share Image',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.burntCopper,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (_exportingImage || _exportingPdf)
                        ? null
                        : _handleSharePdf,
                    icon: _exportingPdf
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.pureWhite,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: Text(_exportingPdf ? 'Creating...' : 'Share PDF'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.deepEspresso,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Secondary Row: Copy Text + Close
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(
                          text: _buildReceiptCopyText(
                            tx,
                            token: token,
                            pins: pins,
                            options: options,
                          ),
                        ),
                      );
                      _showSnack('Receipt copied to clipboard.');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text('Copy Text'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.deepEspresso : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? AppColors.pureWhite : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall(
                  context,
                  color: active ? AppColors.pureWhite : AppColors.textSecondary,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceOptionChip extends StatelessWidget {
  const _PriceOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.burntCopper : AppColors.pureWhite,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.burntCopper : AppColors.warmBorder,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall(
            context,
            color: selected ? AppColors.pureWhite : AppColors.deepEspresso,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _HighlightCopyBox extends StatelessWidget {
  const _HighlightCopyBox({
    required this.label,
    required this.value,
    required this.onCopied,
  });

  final String label;
  final String value;
  final VoidCallback onCopied;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.softCopperTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.warmCaramel.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: AppTextStyles.labelSmall(
              context,
              color: AppColors.burntCopper,
            ).copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.6),
          ),
          const SizedBox(height: 6),
          SelectableText(
            value,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium(
              context,
              color: AppColors.deepEspresso,
            ).copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.8),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              onCopied();
            },
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.warmBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: AppColors.burntCopper,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Copy',
                    style: AppTextStyles.labelSmall(
                      context,
                      color: AppColors.burntCopper,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.hairlineBorder),
              ),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 102,
            child: Text(
              label,
              style: AppTextStyles.bodySmall(
                context,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodySmall(
                context,
                color: AppColors.textPrimary,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
