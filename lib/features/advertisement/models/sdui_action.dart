import 'package:flutter/foundation.dart';

/// Supported server-driven tap/click actions for advertisements.
enum SduiActionType {
  inAppWebview,
  inAppDetail,
  externalUrl,
  deepLink,
  bottomSheet,
  call,
  whatsapp,
  none;

  static SduiActionType fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'in_app_webview':
      case 'inappwebview':
      case 'in-app':
      case 'in_app':
      case 'inapp':
      case 'webview':
      case 'url':
        return SduiActionType.inAppWebview;
      case 'in_app_detail':
      case 'in-app-detail':
      case 'detail':
        return SduiActionType.inAppDetail;
      case 'external_url':
      case 'externalurl':
      case 'external':
        return SduiActionType.externalUrl;
      case 'deep_link':
      case 'deeplink':
        return SduiActionType.deepLink;
      case 'bottom_sheet':
      case 'bottomsheet':
        return SduiActionType.bottomSheet;
      case 'call':
      case 'phone':
        return SduiActionType.call;
      case 'whatsapp':
        return SduiActionType.whatsapp;
      default:
        return SduiActionType.none;
    }
  }

  String toJsonString() {
    switch (this) {
      case SduiActionType.inAppWebview:
        return 'in_app_webview';
      case SduiActionType.inAppDetail:
        return 'in_app_detail';
      case SduiActionType.externalUrl:
        return 'external_url';
      case SduiActionType.deepLink:
        return 'deep_link';
      case SduiActionType.bottomSheet:
        return 'bottom_sheet';
      case SduiActionType.call:
        return 'call';
      case SduiActionType.whatsapp:
        return 'whatsapp';
      case SduiActionType.none:
        return 'none';
    }
  }
}

@immutable
class SduiAction {
  final SduiActionType type;
  final String? url;
  final String? route;
  final String? title;
  final String? message;
  final String? phone;
  final Map<String, dynamic> params;

  const SduiAction({
    this.type = SduiActionType.none,
    this.url,
    this.route,
    this.title,
    this.message,
    this.phone,
    this.params = const {},
  });

  bool get isExecutable => type != SduiActionType.none;

  factory SduiAction.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) {
      return const SduiAction();
    }
    final rawParams = json['params'];
    return SduiAction(
      type: SduiActionType.fromString(
        (json['type'] ?? json['action'])?.toString(),
      ),
      url: json['url']?.toString(),
      route: json['route']?.toString(),
      title: json['title']?.toString(),
      message: json['message']?.toString(),
      phone: json['phone']?.toString(),
      params: rawParams is Map<String, dynamic> ? rawParams : const {},
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.toJsonString(),
        if (url != null) 'url': url,
        if (route != null) 'route': route,
        if (title != null) 'title': title,
        if (message != null) 'message': message,
        if (phone != null) 'phone': phone,
        if (params.isNotEmpty) 'params': params,
      };
}
