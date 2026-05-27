import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaystackWebView extends StatefulWidget {
  final String checkoutUrl;
  final Future<String?> Function() onComplete;
  final VoidCallback onDone;

  const PaystackWebView({
    super.key,
    required this.checkoutUrl,
    required this.onComplete,
    required this.onDone,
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
            if (uri != null &&
                uri.host.contains(_redirectHost)) {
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
      final status = await widget.onComplete();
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

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !_verifying && !_resultReady,
      child: Scaffold(
        appBar: _resultReady || _verifying
            ? null
            : AppBar(
                backgroundColor: AppColors.primaryLight,
                title: const Text('Complete Payment'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_verifying) const _VerifyingOverlay(),
            if (_resultReady)
              _StatusOverlay(status: _status, onDone: widget.onDone),
          ],
        ),
      ),
    );
  }
}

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

class _StatusOverlay extends StatelessWidget {
  final String? status;
  final VoidCallback onDone;

  const _StatusOverlay({required this.status, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final isSuccess = status == 'success';
    final isPending = status == 'pending';

    final icon = isSuccess
        ? Icons.check_circle_rounded
        : isPending
            ? Icons.hourglass_top_rounded
            : Icons.error_outline_rounded;

    final color = isSuccess
        ? const Color(0xFF16A34A)
        : isPending
            ? const Color(0xFFF59E0B)
            : const Color(0xFFDC2626);

    final title = isSuccess
        ? 'Payment Successful'
        : isPending
            ? 'Payment Pending'
            : 'Payment Not Found';

    final message = isSuccess
        ? 'Your payment has been confirmed.'
        : isPending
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
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Done',
                style: AppTextStyles.normal600(
                    fontSize: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
