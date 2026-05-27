import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/utils/payment_amount_formatter.dart';

class PaystackWebView extends StatefulWidget {
  final String checkoutUrl;
  final Future<String?> Function() onComplete;
  final void Function(String? status) onDone;
  final double amount;
  final String reference;

  const PaystackWebView({
    super.key,
    required this.checkoutUrl,
    required this.onComplete,
    required this.onDone,
    required this.amount,
    required this.reference,
  });

  @override
  State<PaystackWebView> createState() => _PaystackWebViewState();
}

class _PaystackWebViewState extends State<PaystackWebView> {
  late final WebViewController _controller;
  bool _posted = false;
  bool _verifying = false;
  bool _resultReady = false;
  String? _status;

  static const _redirectHost = 'linkskool.com';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null && uri.host.contains(_redirectHost)) {
              _verify();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  Future<void> _verify() async {
    if (_posted) return;
    _posted = true;

    setState(() => _verifying = true);
    try {
      String? status;
      // Retry up to 5 times with a 3-second gap before concluding
      for (int attempt = 1; attempt <= 5; attempt++) {
        status = await widget.onComplete();
        if (status == 'success') break;
        if (attempt < 5) await Future.delayed(const Duration(seconds: 3));
      }
      if (mounted) {
        setState(() {
          _status = status;
          _verifying = false;
          _resultReady = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _verifying = false;
          _resultReady = true;
        });
      }
    }
  }

  Future<void> _handleBack() async {
    if (_verifying || _resultReady || _posted) return;

    final navigator = Navigator.of(context);
    final check = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Leave payment?',
          style: AppTextStyles.normal700(
              fontSize: 16, color: AppColors.backgroundDark),
        ),
        content: Text(
          'If you already completed payment, tap "Check Status" to verify. '
          'Otherwise tap "Go Back" to cancel.',
          style: AppTextStyles.normal400(
              fontSize: 13, color: AppColors.text10Light),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Go Back',
              style: AppTextStyles.normal500(
                  fontSize: 14, color: AppColors.text10Light),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2F55DD),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'Check Status',
              style: AppTextStyles.normal600(
                  fontSize: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (check == true) {
      _verify();
    } else if (check == false) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: _resultReady || _verifying
            ? null
            : AppBar(
                backgroundColor: AppColors.primaryLight,
                title: const Text('Complete Payment'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _handleBack,
                ),
              ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_verifying) const _VerifyingOverlay(),
            if (_resultReady)
              _StatusOverlay(
                status: _status,
                amount: widget.amount,
                reference: widget.reference,
                onDone: () => widget.onDone(_status),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── verifying overlay ────────────────────────────────────────────────────────
class _VerifyingOverlay extends StatelessWidget {
  const _VerifyingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF2F55DD)),
            const SizedBox(height: 20),
            Text(
              'Verifying payment…',
              style: AppTextStyles.normal500(
                  fontSize: 15, color: AppColors.backgroundDark),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── status overlay ───────────────────────────────────────────────────────────
class _StatusOverlay extends StatelessWidget {
  final String? status;
  final double amount;
  final String reference;
  final VoidCallback onDone;

  const _StatusOverlay({
    required this.status,
    required this.amount,
    required this.reference,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    if (status == 'success') {
      return _SuccessView(
          amount: amount, reference: reference, onDone: onDone);
    }

    final isPending = status == 'pending';
    final icon = isPending
        ? Icons.hourglass_top_rounded
        : Icons.error_outline_rounded;
    final color =
        isPending ? const Color(0xFFF59E0B) : const Color(0xFFDC2626);
    final title = isPending ? 'Payment Pending' : 'Payment Not Found';
    final message = isPending
        ? 'Your payment is being processed. Check back shortly.'
        : 'We could not confirm your payment. Contact support if you were charged.';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 72, color: color),
          const SizedBox(height: 20),
          Text(
            title,
            style: AppTextStyles.normal700(
                fontSize: 22, color: AppColors.backgroundDark),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: AppTextStyles.normal400(
                fontSize: 14, color: AppColors.text10Light),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onDone,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Done',
                  style: AppTextStyles.normal600(
                      fontSize: 16, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── success view ─────────────────────────────────────────────────────────────
class _SuccessView extends StatelessWidget {
  final double amount;
  final String reference;
  final VoidCallback onDone;

  const _SuccessView({
    required this.amount,
    required this.reference,
    required this.onDone,
  });

  String _shortRef() {
    if (reference.length <= 14) return reference;
    return '${reference.substring(0, 6)}…${reference.substring(reference.length - 6)}';
  }

  String _dateStr() {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // icon badge
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFDCFCE7),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 54,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Payment Successful!',
                style: AppTextStyles.normal700(
                    fontSize: 24, color: AppColors.backgroundDark),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Your payment has been confirmed',
                style: AppTextStyles.normal400(
                    fontSize: 14, color: AppColors.text10Light),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              // amount card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    vertical: 20, horizontal: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  children: [
                    Text(
                      'Amount Paid',
                      style: AppTextStyles.normal400(
                          fontSize: 13, color: const Color(0xFF16A34A)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatPaymentAmount(amount),
                      style: AppTextStyles.normal700(
                          fontSize: 28, color: const Color(0xFF15803D)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // reference + date
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Reference',
                            style: AppTextStyles.normal400(
                                fontSize: 12,
                                color: AppColors.text10Light)),
                        Text(_shortRef(),
                            style: AppTextStyles.normal600(
                                fontSize: 12,
                                color: AppColors.backgroundDark)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Date',
                            style: AppTextStyles.normal400(
                                fontSize: 12,
                                color: AppColors.text10Light)),
                        Text(_dateStr(),
                            style: AppTextStyles.normal600(
                                fontSize: 12,
                                color: AppColors.backgroundDark)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onDone,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Done',
                      style: AppTextStyles.normal600(
                          fontSize: 16, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
