import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:linkschool/modules/common/app_colors.dart';

class PaystackWebView extends StatefulWidget {
  final String checkoutUrl;
  final Future<void> Function() onComplete;

  const PaystackWebView({
    super.key,
    required this.checkoutUrl,
    required this.onComplete,
  });

  @override
  State<PaystackWebView> createState() => _PaystackWebViewState();
}

class _PaystackWebViewState extends State<PaystackWebView> {
  late final WebViewController _controller;
  bool _posted = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (_) => NavigationDecision.navigate,
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  Future<void> _postPaymentData() async {
    if (_posted) return;
    _posted = true;
    await widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        await _postPaymentData();
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.primaryLight,
          title: const Text('Complete Payment'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _postPaymentData,
          ),
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }
}
