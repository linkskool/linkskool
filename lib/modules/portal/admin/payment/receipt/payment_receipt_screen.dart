import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dotted_line/dotted_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/portal/model/admin/payment/payment_receipt_data.dart';
import 'package:linkschool/modules/portal/services/staff/settings_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PaymentReceiptScreen extends StatefulWidget {
  final PaymentReceiptData receiptData;
  final String levelName;
  final String className;

  const PaymentReceiptScreen({
    super.key,
    required this.receiptData,
    required this.levelName,
    required this.className,
  });

  @override
  State<PaymentReceiptScreen> createState() => _PaymentReceiptScreenState();
}

class _PaymentReceiptScreenState extends State<PaymentReceiptScreen> {
  final GlobalKey _receiptKey = GlobalKey();
  bool _isGenerating = false;

  ReceiptInfo get _receipt => widget.receiptData.receipt;
  InvoiceInfo get _invoice => widget.receiptData.invoice;
  OutstandingSummary get _outstanding => widget.receiptData.outstandingSummary;

  // Prefer paid_summary items; fall back to receipt.itemsPaid
  List<FeeItem> get _displayItems {
    final summaryItems = widget.receiptData.paidSummary.items;
    if (summaryItems.isNotEmpty) return summaryItems;
    return _receipt.itemsPaid;
  }

  // Compute total from items, fall back to receipt.amount
  double get _displayTotal {
    final items = _displayItems;
    if (items.isNotEmpty) {
      return items.fold(0.0, (sum, item) => sum + item.amount);
    }
    return _receipt.amount;
  }

  bool get _hasInvoice => _invoice.id > 0;
  bool get _hasOutstanding => _outstanding.hasOutstanding;

  Future<Uint8List?> _generatePdf() async {
    try {
      final boundary = _receiptKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) => pw.Center(
            child: pw.Image(pw.MemoryImage(pngBytes)),
          ),
        ),
      );
      return pdf.save();
    } catch (_) {
      return null;
    }
  }

  Future<void> _handleAction({required bool isShare}) async {
    setState(() => _isGenerating = true);
    final pdfData = await _generatePdf();
    if (!mounted) return;
    setState(() => _isGenerating = false);

    if (pdfData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not generate receipt')),
      );
      return;
    }

    final ref = _receipt.reference.isNotEmpty
        ? _receipt.reference
        : _receipt.id.toString();
    final filename = 'receipt_$ref.pdf';

    if (isShare) {
      await Printing.sharePdf(bytes: pdfData, filename: filename);
    } else {
      await Printing.layoutPdf(onLayout: (_) async => pdfData, name: filename);
    }
  }

  @override
  Widget build(BuildContext context) {
    final schoolName = SettingsService.getSchoolName();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FC),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.backgroundDark,
          ),
        ),
        title: Text(
          'Payment receipt',
          style: AppTextStyles.normal700(
            fontSize: 20,
            color: AppColors.backgroundDark,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: RepaintBoundary(
                key: _receiptKey,
                child: Container(
                  // White outer bg so exported PDF has no coloured fringe
                  color: Colors.white,
                  child: _ReceiptDocument(
                    receipt: _receipt,
                    invoice: _hasInvoice ? _invoice : null,
                    outstanding: _hasOutstanding ? _outstanding : null,
                    displayItems: _displayItems,
                    displayTotal: _displayTotal,
                    levelName: widget.levelName,
                    className: widget.className,
                    schoolName: schoolName,
                  ),
                ),
              ),
            ),
          ),
          _ActionBar(
            isGenerating: _isGenerating,
            onShare: () => _handleAction(isShare: true),
            onDownload: () => _handleAction(isShare: false),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// THE SINGLE RECEIPT DOCUMENT
// ─────────────────────────────────────────────────────────────────────────────

class _ReceiptDocument extends StatelessWidget {
  final ReceiptInfo receipt;
  final InvoiceInfo? invoice;
  final OutstandingSummary? outstanding;
  final List<FeeItem> displayItems;
  final double displayTotal;
  final String levelName;
  final String className;
  final String schoolName;

  const _ReceiptDocument({
    required this.receipt,
    required this.invoice,
    required this.outstanding,
    required this.displayItems,
    required this.displayTotal,
    required this.levelName,
    required this.className,
    required this.schoolName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── 1. Receipt header ──
          _HeroSection(receipt: receipt, schoolName: schoolName),

          // ── 2. Student info ──
          _StudentSection(
            receipt: receipt,
            levelName: levelName,
            className: className,
          ),

          // ── 3. Items paid ──
          const _ReceiptDivider(),
          _ItemsSection(items: displayItems, total: displayTotal),

          // ── 4. Outstanding (conditional) ──
          if (outstanding != null) ...[
            const _ReceiptDivider(),
            _OutstandingSection(summary: outstanding!),
          ],

          // ── 5. Invoice summary (conditional) ──
          if (invoice != null) ...[
            const _ReceiptDivider(),
            _InvoiceSummarySection(invoice: invoice!),
          ],

          // ── 6. Payment details ──
          const _ReceiptDivider(),
          _DetailsSection(receipt: receipt),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HERO SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  final ReceiptInfo receipt;
  final String schoolName;

  const _HeroSection({required this.receipt, required this.schoolName});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFF16A34A), width: 5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFEFFAF3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: Color(0xFF16A34A),
                size: 24,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (schoolName.isNotEmpty)
            Text(
              schoolName,
              style: AppTextStyles.normal700(
                fontSize: 18,
                color: AppColors.backgroundDark,
              ),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 12),
          Center(child: _StatusBadge(isPaid: receipt.isPaid)),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5EAF3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Amount paid',
                  style: AppTextStyles.normal600(
                    fontSize: 12,
                    color: AppColors.text10Light,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const NairaSvgIcon(
                        color: AppColors.backgroundDark,
                        size: 28,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatNumber(receipt.amount),
                        style: AppTextStyles.normal700(
                          fontSize: 38,
                          color: const Color(0xFF14532D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const DottedLine(
            dashColor: Color(0xFFD1D5DB),
            dashLength: 6,
            dashGapLength: 4,
            lineThickness: 1,
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isPaid;
  const _StatusBadge({required this.isPaid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      decoration: BoxDecoration(
        color: isPaid ? const Color(0xFFEFFAF3) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isPaid ? const Color(0xFFBBF7D0) : const Color(0xFFFBD38D),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPaid ? Icons.check_circle_rounded : Icons.access_time_rounded,
            color: isPaid ? const Color(0xFF16A34A) : const Color(0xFFB45309),
            size: 16,
          ),
          const SizedBox(width: 7),
          Text(
            isPaid ? 'PAYMENT CONFIRMED' : 'PENDING',
            style: AppTextStyles.normal700(
              fontSize: 12,
              color: isPaid ? const Color(0xFF166534) : const Color(0xFF92400E),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STUDENT SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _StudentSection extends StatelessWidget {
  final ReceiptInfo receipt;
  final String levelName;
  final String className;

  const _StudentSection({
    required this.receipt,
    required this.levelName,
    required this.className,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            receipt.name,
            style: AppTextStyles.normal700(
              fontSize: 19,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Reg No: ${receipt.regNo}',
            style: AppTextStyles.normal500(
              fontSize: 14,
              color: AppColors.text10Light,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (levelName.isNotEmpty) _Tag(levelName),
              if (className.isNotEmpty) _Tag(className),
              _Tag(receipt.termName),
              _Tag(receipt.sessionText),
            ],
          ),
          const SizedBox(height: 12),
          _LabelValueRow(label: 'Date', value: receipt.formattedDate),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ITEMS PAID SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _ItemsSection extends StatelessWidget {
  final List<FeeItem> items;
  final double total;

  const _ItemsSection({required this.items, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionBand(
          icon: Icons.receipt_long_outlined,
          label: 'ITEMS PAID',
          iconColor: AppColors.backgroundDark,
          textColor: AppColors.backgroundDark,
          bgColor: const Color(0xFFF7F9FC),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            children: [
              ...items.map(
                (item) => _FeeRow(
                  name: item.feeName,
                  amount: item.amount,
                  nameColor: AppColors.backgroundDark,
                  amountColor: AppColors.backgroundDark,
                ),
              ),
              const SizedBox(height: 10),
              const DottedLine(
                dashColor: Color(0xFFD1D5DB),
                dashLength: 5,
                dashGapLength: 3,
                lineThickness: 1,
              ),
              const SizedBox(height: 10),
              _FeeRow(
                name: 'Total Paid',
                amount: total,
                nameColor: AppColors.backgroundDark,
                amountColor: const Color(0xFF16A34A),
                isBold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OUTSTANDING SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _OutstandingSection extends StatelessWidget {
  final OutstandingSummary summary;
  const _OutstandingSection({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionBand(
          icon: Icons.warning_amber_rounded,
          label: 'OUTSTANDING BALANCE',
          iconColor: const Color(0xFFF59E0B),
          textColor: const Color(0xFF92400E),
          bgColor: const Color(0xFFFFF7ED),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            children: [
              ...summary.items.map(
                (item) => _FeeRow(
                  name: item.feeName,
                  amount: item.amount,
                  nameColor: const Color(0xFF92400E),
                  amountColor: const Color(0xFFB45309),
                ),
              ),
              const SizedBox(height: 10),
              const DottedLine(
                dashColor: Color(0xFFFBD38D),
                dashLength: 5,
                dashGapLength: 3,
                lineThickness: 1,
              ),
              const SizedBox(height: 10),
              _FeeRow(
                name: 'Amount Due',
                amount: summary.total,
                nameColor: const Color(0xFF92400E),
                amountColor: const Color(0xFFDC2626),
                isBold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// INVOICE SUMMARY SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _InvoiceSummarySection extends StatelessWidget {
  final InvoiceInfo invoice;
  const _InvoiceSummarySection({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionBand(
          icon: Icons.summarize_outlined,
          label: 'INVOICE SUMMARY',
          iconColor: AppColors.backgroundDark,
          textColor: AppColors.backgroundDark,
          bgColor: const Color(0xFFF7F9FC),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            children: [
              _LabelValueRow(
                label: 'Invoice Total',
                value: formatPaymentAmount(invoice.amount),
              ),
              _LabelValueRow(
                label: 'Amount Paid',
                value: formatPaymentAmount(invoice.amountPaid),
                valueColor: const Color(0xFF16A34A),
              ),
              if (invoice.amountDue > 0)
                _LabelValueRow(
                  label: 'Amount Due',
                  value: formatPaymentAmount(invoice.amountDue),
                  valueColor: const Color(0xFFDC2626),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PAYMENT DETAILS SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _DetailsSection extends StatelessWidget {
  final ReceiptInfo receipt;
  const _DetailsSection({required this.receipt});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionBand(
          icon: Icons.info_outline_rounded,
          label: 'PAYMENT DETAILS',
          iconColor: AppColors.backgroundDark,
          textColor: AppColors.backgroundDark,
          bgColor: const Color(0xFFF7F9FC),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
          child: Column(
            children: [
              _LabelValueRow(label: 'Session', value: receipt.sessionText),
              _LabelValueRow(label: 'Term', value: receipt.termName),
              if (receipt.reference.isNotEmpty)
                _LabelValueRow(
                  label: 'Reference',
                  value: receipt.reference,
                  valueColor: AppColors.backgroundDark,
                  valueMaxLines: 2,
                ),
              if (receipt.memo.isNotEmpty)
                _LabelValueRow(label: 'Memo', value: receipt.memo),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTION BAR
// ─────────────────────────────────────────────────────────────────────────────

class _ActionBar extends StatelessWidget {
  final bool isGenerating;
  final VoidCallback onShare;
  final VoidCallback onDownload;

  const _ActionBar({
    required this.isGenerating,
    required this.onShare,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 14 + bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE5EAF3))),
      ),
      child: isGenerating
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF16A34A),
                ),
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onShare,
                    icon: const Icon(Icons.share_outlined, size: 20),
                    label: Text(
                      'Share',
                      style: AppTextStyles.normal600(
                        fontSize: 16,
                        color: const Color(0xFF166534),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF166534),
                      side: const BorderSide(color: Color(0xFF16A34A)),
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onDownload,
                    icon: const Icon(Icons.download_outlined, size: 20),
                    label: Text(
                      'Download',
                      style: AppTextStyles.normal600(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED SMALL WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _ReceiptDivider extends StatelessWidget {
  const _ReceiptDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: DottedLine(
        dashColor: Color(0xFFD1D5DB),
        dashLength: 6,
        dashGapLength: 4,
        lineThickness: 1,
      ),
    );
  }
}

class _SectionBand extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;
  final Color bgColor;

  const _SectionBand({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.textColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: bgColor,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Row(
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Text(
        label,
        style: AppTextStyles.normal600(
          fontSize: 12,
          color: AppColors.backgroundDark,
        ),
      ),
    );
  }
}

// Fee row: name left, amount right (used in items / outstanding sections)
class _FeeRow extends StatelessWidget {
  final String name;
  final double amount;
  final Color nameColor;
  final Color amountColor;
  final bool isBold;

  const _FeeRow({
    required this.name,
    required this.amount,
    required this.nameColor,
    required this.amountColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: isBold
                  ? AppTextStyles.normal700(fontSize: 15, color: nameColor)
                  : AppTextStyles.normal500(fontSize: 15, color: nameColor),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatPaymentAmount(amount),
            style: isBold
                ? AppTextStyles.normal700(fontSize: 16, color: amountColor)
                : AppTextStyles.normal600(fontSize: 15, color: amountColor),
          ),
        ],
      ),
    );
  }
}

// Label/value row: fixed-width label left, value right (used in details sections)
class _LabelValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final int? valueMaxLines;

  const _LabelValueRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueMaxLines,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: AppTextStyles.normal500(
                fontSize: 14,
                color: AppColors.text10Light,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: valueMaxLines,
              overflow: valueMaxLines != null ? TextOverflow.ellipsis : null,
              style: AppTextStyles.normal600(
                fontSize: 14,
                color: valueColor ?? AppColors.backgroundDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatNumber(double amount) {
  final value = amount.abs().toStringAsFixed(2);
  final parts = value.split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  return '$whole.${parts.last}';
}
