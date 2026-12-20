import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Object? createMobileWebViewController({
  required String initialUrl,
  required String origin,
  required String exerciseName,
  required String? Function(String url) extractYoutubeId,
  required VoidCallback onPageFinished,
}) {
  late final WebViewController ctrl;
  ctrl = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setNavigationDelegate(NavigationDelegate(
      onNavigationRequest: (NavigationRequest request) {
        if (request.url.contains('youtube.com/watch') || request.url.contains('youtube.com/results')) {
          final newId = extractYoutubeId(request.url);
          final newUrl = newId != null
              ? 'https://www.youtube.com/embed/$newId?autoplay=0&playsinline=1&rel=0&modestbranding=1&fs=0&iv_load_policy=3&origin=$origin'
              : 'https://www.youtube.com/embed?listType=search&list=${Uri.encodeComponent(exerciseName)}';
          ctrl.loadRequest(Uri.parse(newUrl));
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
      },
      onPageFinished: (String _) => onPageFinished(),
    ))
    ..loadRequest(Uri.parse(initialUrl));
  return ctrl;
}

void reloadMobileWebView(Object? controller, String url) {
  if (controller is WebViewController) {
    controller.loadRequest(Uri.parse(url));
  }
}

void clearWebViewCache(Object? controller) {
  if (controller is WebViewController) {
    try { controller.clearCache(); } catch (_) {}
  }
}

Widget buildMobileWebView(Object? controller) {
  if (controller is WebViewController) {
    return WebViewWidget(controller: controller);
  }
  return const SizedBox.shrink();
}
