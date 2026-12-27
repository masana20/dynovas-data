import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/data/mock_data.dart';
import '../../core/utils/formatters.dart';

enum ReceiptPriceDisplay { showOriginal, hidePrice, customPrice }

class ReceiptDisplayOptions {
  const ReceiptDisplayOptions({
    this.isShopReceipt = false,
    this.priceDisplay = ReceiptPriceDisplay.showOriginal,
    this.customPriceNgn,
    this.shopName,
  });

  final bool isShopReceipt;
  final ReceiptPriceDisplay priceDisplay;
  final int? customPriceNgn;
  final String? shopName;

  bool get showBalanceAfter => !isShopReceipt;

  bool get showPrice =>
      !isShopReceipt || priceDisplay != ReceiptPriceDisplay.hidePrice;

  int? displayedAmountNgn(DemoTransaction tx) {
    if (!showPrice) return null;
    if (isShopReceipt &&
        priceDisplay == ReceiptPriceDisplay.customPrice &&
        customPriceNgn != null &&
        customPriceNgn! > 0) {
      return customPriceNgn;
    }
    return tx.amountNgn;
  }

  String? get cleanShopName {
    final s = shopName?.trim();
    return (s != null && s.isNotEmpty) ? s : null;
  }
}

String? extractDeliveryMessage(DemoTransaction tx) {
  final direct = tx.meta['deliveryMessage']?.toString().trim();
  if (direct != null && direct.isNotEmpty) return direct;
  final vr = tx.meta['vendorRaw'];
  if (vr is Map) {
    for (final key in const ['response', 'api_response', 'message', 'msg']) {
      final raw = vr[key]?.toString().trim();
      if (raw != null && raw.length >= 6) {
        final shareIdx = raw.indexOf('Share link http');
        return shareIdx > 10 ? raw.substring(0, shareIdx).trim() : raw;
      }
    }
  }
  return null;
}

String? extractDataVolume(DemoTransaction tx) {
  final v = tx.meta['volume']?.toString().trim();
  if (v != null && v.isNotEmpty) return v;
  return null;
}

String? extractDataValidity(DemoTransaction tx) {
  final v = tx.meta['validity']?.toString().trim();
  if (v != null && v.isNotEmpty) return v;
  return null;
}

String? extractPlanType(DemoTransaction tx) {
  final v = tx.meta['category']?.toString().trim();
  if (v != null && v.isNotEmpty) return v;
  return null;
}

String _safeFileRef(String ref) {
  final cleaned = ref.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  return cleaned.isEmpty ? 'receipt' : cleaned;
}

String _pdfSafeText(String input) {
  return input
      .replaceAll('₦', 'NGN ')
      .replaceAll('•', '|')
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('×', 'x');
}

String _pdfMoney(int amountNgn) {
  final formatted = DynovasFormatters.ngn(amountNgn).replaceAll('₦', '');
  return 'NGN $formatted';
}

PdfColor _pdfStatusColor(String normalizedStatus) {
  switch (normalizedStatus) {
    case 'pending':
      return PdfColor.fromInt(0xFFD97706);
    case 'refunded':
      return PdfColor.fromInt(0xFF2563EB);
    case 'failed':
      return PdfColor.fromInt(0xFFDC2626);
    default:
      return PdfColor.fromInt(0xFF16A34A);
  }
}

PdfColor _pdfStatusBgColor(String normalizedStatus) {
  switch (normalizedStatus) {
    case 'pending':
      return PdfColor.fromInt(0xFFFFFBEB);
    case 'refunded':
      return PdfColor.fromInt(0xFFEFF6FF);
    case 'failed':
      return PdfColor.fromInt(0xFFFEF2F2);
    default:
      return PdfColor.fromInt(0xFFF0FDF4);
  }
}

String _statusLabelForPdf(String normalizedStatus, {bool isShop = false}) {
  switch (normalizedStatus) {
    case 'pending':
      return 'PROCESSING / PENDING';
    case 'refunded':
      return 'REFUNDED';
    case 'failed':
      return 'FAILED';
    default:
      return isShop ? 'DELIVERED / SUCCESSFUL' : 'SUCCESSFUL';
  }
}

/// Captures a RepaintBoundary widget as high-resolution PNG bytes (3x pixel ratio).
Future<Uint8List?> captureReceiptPngBytes(
  GlobalKey boundaryKey, {
  double pixelRatio = 3.0,
}) async {
  final boundary =
      boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) return null;

  final image = await boundary.toImage(pixelRatio: pixelRatio);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Generates a branded, crisp single-page A5 PDF Transaction Receipt.
Future<Uint8List> buildReceiptPdfBytes(
  DemoTransaction tx, {
  String? token,
  List<String> pins = const [],
  ReceiptDisplayOptions options = const ReceiptDisplayOptions(),
}) async {
  final doc = pw.Document(
    title: 'Dynovas Data Receipt - ${tx.reference}',
    author: options.cleanShopName ?? 'Dynovas Integrated Limited',
  );

  pw.MemoryImage? logoImage;
  try {
    final logoBytes = await rootBundle.load(
      'assets/images/dynovas_data_logo_compact.png',
    );
    logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
  } catch (_) {
    logoImage = null;
  }

  const espresso = PdfColor.fromInt(0xFF250D01);
  const copper = PdfColor.fromInt(0xFF8B3704);
  const warmCream = PdfColor.fromInt(0xFFFAF6F3);
  const warmBorder = PdfColor.fromInt(0xFFEDE6E1);
  const textSecondary = PdfColor.fromInt(0xFF6B7280);
  const tokenBg = PdfColor.fromInt(0xFFFDF4EC);
  const tokenBorder = PdfColor.fromInt(0xFFE8C5A8);
  const confirmBg = PdfColor.fromInt(0xFFF0FDF4);
  const confirmBorder = PdfColor.fromInt(0xFFBBF7D0);
  const confirmText = PdfColor.fromInt(0xFF15803D);

  final normalizedStatus = tx.normalizedStatus;
  final statusColor = _pdfStatusColor(normalizedStatus);
  final statusBg = _pdfStatusBgColor(normalizedStatus);
  final statusLabel = _statusLabelForPdf(
    normalizedStatus,
    isShop: options.isShopReceipt,
  );

  final displayedAmount = options.displayedAmountNgn(tx);
  final volume = extractDataVolume(tx);
  final validity = extractDataValidity(tx);
  final planType = extractPlanType(tx);
  final deliveryMessage = extractDeliveryMessage(tx);
  final shopName = options.cleanShopName;

  final rows = <(String, String)>[
    ('Service', _pdfSafeText(tx.title)),
    if (volume != null)
      (
        'Data Bundle',
        _pdfSafeText(planType != null ? '$volume ($planType)' : volume),
      ),
    if (validity != null) ('Validity', _pdfSafeText(validity)),
    ('Network / Provider', _pdfSafeText(tx.provider)),
    if (tx.recipient.isNotEmpty) ('Recipient', _pdfSafeText(tx.recipient)),
    if (displayedAmount != null) ('Amount', _pdfMoney(displayedAmount)),
    if (options.showBalanceAfter && tx.balanceAfterNgn != null)
      ('Balance After', _pdfMoney(tx.balanceAfterNgn!)),
    ('Reference', _pdfSafeText(tx.reference)),
    ('Date & Time', _pdfSafeText(DynovasFormatters.fullDate(tx.timestamp))),
  ];

  final heroHeadline = displayedAmount != null
      ? '${options.isShopReceipt ? '' : (tx.isCreditTx ? '+' : '-')}${_pdfMoney(displayedAmount)}'
      : (volume != null
            ? _pdfSafeText('$volume ${tx.provider} DATA')
            : _pdfSafeText(tx.title));

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(20),
      build: (pw.Context ctx) {
        return pw.Container(
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            borderRadius: pw.BorderRadius.circular(14),
            border: pw.Border.all(color: warmBorder, width: 1.2),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Top Branded Header Bar
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: const pw.BoxDecoration(
                  color: espresso,
                  borderRadius: pw.BorderRadius.only(
                    topLeft: pw.Radius.circular(13),
                    topRight: pw.Radius.circular(13),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            _pdfSafeText(
                              shopName != null
                                  ? shopName.toUpperCase()
                                  : 'DYNOVAS DATA',
                            ),
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.7,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            options.isShopReceipt
                                ? 'CUSTOMER DELIVERY RECEIPT'
                                : 'OFFICIAL TRANSACTION RECEIPT',
                            style: pw.TextStyle(
                              color: PdfColor.fromInt(0xFFF3C6A5),
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (logoImage != null) ...[
                      pw.SizedBox(width: 8),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.white,
                          borderRadius: pw.BorderRadius.circular(8),
                        ),
                        child: pw.Image(logoImage, height: 22),
                      ),
                    ],
                  ],
                ),
              ),

              pw.Padding(
                padding: const pw.EdgeInsets.all(18),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    // Status Pill (borderRadius <= height/2 so package:pdf draws clean corners)
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: pw.BoxDecoration(
                        color: statusBg,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: statusColor, width: 0.8),
                      ),
                      child: pw.Text(
                        statusLabel,
                        style: pw.TextStyle(
                          color: statusColor,
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 10),

                    // Hero (Amount or Data Plan Delivered)
                    pw.Text(
                      heroHeadline,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        color: espresso,
                        fontSize: displayedAmount != null ? 22 : 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _pdfSafeText(
                        displayedAmount == null && validity != null
                            ? '${tx.title} | Valid $validity'
                            : tx.title,
                      ),
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        color: textSecondary,
                        fontSize: 10.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),

                    // Real Network Delivery Confirmation Box
                    if (deliveryMessage != null &&
                        normalizedStatus == 'successful') ...[
                      pw.SizedBox(height: 10),
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(9),
                        decoration: pw.BoxDecoration(
                          color: confirmBg,
                          borderRadius: pw.BorderRadius.circular(8),
                          border: pw.Border.all(
                            color: confirmBorder,
                            width: 0.8,
                          ),
                        ),
                        child: pw.Column(
                          children: [
                            pw.Text(
                              'NETWORK DELIVERY CONFIRMATION',
                              style: pw.TextStyle(
                                color: confirmText,
                                fontSize: 7.5,
                                fontWeight: pw.FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            pw.SizedBox(height: 3),
                            pw.Text(
                              _pdfSafeText(deliveryMessage),
                              textAlign: pw.TextAlign.center,
                              style: const pw.TextStyle(
                                color: confirmText,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Failure / Refund Note
                    if (tx.failureReason != null &&
                        tx.failureReason!.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 10),
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(9),
                        decoration: pw.BoxDecoration(
                          color: statusBg,
                          borderRadius: pw.BorderRadius.circular(8),
                          border: pw.Border.all(color: statusColor, width: 0.6),
                        ),
                        child: pw.Text(
                          _pdfSafeText(tx.failureReason!.trim()),
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(color: statusColor, fontSize: 9),
                        ),
                      ),
                    ],

                    // Electricity Token Highlight
                    if (token != null && token.isNotEmpty) ...[
                      pw.SizedBox(height: 12),
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          color: tokenBg,
                          borderRadius: pw.BorderRadius.circular(10),
                          border: pw.Border.all(color: tokenBorder, width: 1),
                        ),
                        child: pw.Column(
                          children: [
                            pw.Text(
                              'ELECTRICITY TOKEN / e-PIN',
                              style: pw.TextStyle(
                                color: copper,
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              token,
                              textAlign: pw.TextAlign.center,
                              style: pw.TextStyle(
                                color: espresso,
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Exam PINs Highlight
                    if (pins.isNotEmpty) ...[
                      pw.SizedBox(height: 12),
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          color: tokenBg,
                          borderRadius: pw.BorderRadius.circular(10),
                          border: pw.Border.all(color: tokenBorder, width: 1),
                        ),
                        child: pw.Column(
                          children: [
                            pw.Text(
                              pins.length == 1
                                  ? 'GENERATED EXAM PIN'
                                  : 'GENERATED EXAM PINs',
                              style: pw.TextStyle(
                                color: copper,
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                                letterSpacing: 0.6,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              pins.join('\n'),
                              textAlign: pw.TextAlign.center,
                              style: pw.TextStyle(
                                color: espresso,
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    pw.SizedBox(height: 12),

                    // Details Card
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(12),
                      decoration: pw.BoxDecoration(
                        color: warmCream,
                        borderRadius: pw.BorderRadius.circular(10),
                        border: pw.Border.all(color: warmBorder, width: 0.9),
                      ),
                      child: pw.Column(
                        children: [
                          for (var i = 0; i < rows.length; i++)
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                vertical: 4.5,
                              ),
                              decoration: i == rows.length - 1
                                  ? null
                                  : const pw.BoxDecoration(
                                      border: pw.Border(
                                        bottom: pw.BorderSide(
                                          color: warmBorder,
                                          width: 0.6,
                                        ),
                                      ),
                                    ),
                              child: pw.Row(
                                mainAxisAlignment:
                                    pw.MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    rows[i].$1,
                                    style: const pw.TextStyle(
                                      color: textSecondary,
                                      fontSize: 9.2,
                                    ),
                                  ),
                                  pw.SizedBox(width: 10),
                                  pw.Expanded(
                                    child: pw.Text(
                                      rows[i].$2,
                                      textAlign: pw.TextAlign.right,
                                      style: pw.TextStyle(
                                        color: espresso,
                                        fontSize: 9.2,
                                        fontWeight: pw.FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // Footer
              pw.Divider(height: 1, thickness: 0.8, color: warmBorder),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: const pw.BoxDecoration(
                  color: warmCream,
                  borderRadius: pw.BorderRadius.only(
                    bottomLeft: pw.Radius.circular(13),
                    bottomRight: pw.Radius.circular(13),
                  ),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      shopName != null
                          ? _pdfSafeText('$shopName | Powered by Dynovas Data')
                          : 'DYNOVAS INTEGRATED LIMITED (RC 9291975)',
                      style: pw.TextStyle(
                        color: espresso,
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'support@dynovasdata.com  |  https://dynovasdata.com',
                      style: const pw.TextStyle(
                        color: textSecondary,
                        fontSize: 7.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  return doc.save();
}

Rect _shareOriginFor(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box != null && box.hasSize) {
    return box.localToGlobal(Offset.zero) & box.size;
  }
  return const Rect.fromLTWH(0, 0, 100, 100);
}

/// Captures the branded receipt widget as a PNG image and opens the native share sheet.
Future<bool> shareReceiptAsImage(
  BuildContext context, {
  required GlobalKey boundaryKey,
  required DemoTransaction transaction,
  required String summaryText,
}) async {
  final bytes = await captureReceiptPngBytes(boundaryKey);
  if (bytes == null || bytes.isEmpty) return false;

  final dir = await getTemporaryDirectory();
  final file = File(
    '${dir.path}/dynovas_receipt_${_safeFileRef(transaction.reference)}.png',
  );
  await file.writeAsBytes(bytes, flush: true);

  if (!context.mounted) return false;
  await Share.shareXFiles(
    [
      XFile(
        file.path,
        mimeType: 'image/png',
        name: 'dynovas_receipt_${_safeFileRef(transaction.reference)}.png',
      ),
    ],
    text: summaryText,
    subject: 'Dynovas Data Receipt — ${transaction.reference}',
    sharePositionOrigin: _shareOriginFor(context),
  );
  return true;
}

/// Builds a branded PDF receipt and opens the native share sheet.
Future<bool> shareReceiptAsPdf(
  BuildContext context, {
  required DemoTransaction transaction,
  String? token,
  List<String> pins = const [],
  ReceiptDisplayOptions options = const ReceiptDisplayOptions(),
}) async {
  final bytes = await buildReceiptPdfBytes(
    transaction,
    token: token,
    pins: pins,
    options: options,
  );
  if (bytes.isEmpty) return false;

  final dir = await getTemporaryDirectory();
  final file = File(
    '${dir.path}/dynovas_receipt_${_safeFileRef(transaction.reference)}.pdf',
  );
  await file.writeAsBytes(bytes, flush: true);

  if (!context.mounted) return false;
  await Share.shareXFiles(
    [
      XFile(
        file.path,
        mimeType: 'application/pdf',
        name: 'dynovas_receipt_${_safeFileRef(transaction.reference)}.pdf',
      ),
    ],
    text: 'Dynovas Data Receipt — ${transaction.reference}',
    subject: 'Dynovas Data Receipt — ${transaction.reference}',
    sharePositionOrigin: _shareOriginFor(context),
  );
  return true;
}
