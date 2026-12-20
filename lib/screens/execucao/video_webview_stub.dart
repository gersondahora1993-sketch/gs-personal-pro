import 'package:flutter/material.dart';

Object? createMobileWebViewController({
  required String initialUrl,
  required String origin,
  required String exerciseName,
  required String? Function(String url) extractYoutubeId,
  required VoidCallback onPageFinished,
}) => null;

void reloadMobileWebView(Object? controller, String url) {}

void clearWebViewCache(Object? controller) {}

Widget buildMobileWebView(Object? controller) => const SizedBox.shrink();
