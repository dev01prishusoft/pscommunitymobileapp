import 'dart:async';

import 'package:dio/dio.dart';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/core/utils/device_identity.dart';

/// Attaches cached non-hardware device audit headers to API requests:
/// `X-Device-Id`, `X-Device-Model`, `X-Platform`, `X-OS-Version`, `X-App-Version`.
///
/// Headers are only sent to the configured API host, values are stripped to
/// printable ASCII and length-capped, and any failure never blocks requests.
class DeviceHeadersInterceptor extends Interceptor {
  DeviceHeadersInterceptor({
    required DeviceIdentity deviceIdentity,
    String Function()? apiBaseUrlProvider,
  }) : _deviceIdentity = deviceIdentity,
       _apiBaseUrlProvider =
           apiBaseUrlProvider ?? (() => AppEnvironment.I.apiBaseUrl);

  static const int maxDeviceIdLength = 100;
  static const int maxDeviceModelLength = 150;
  static const int maxPlatformLength = 20;
  static const int maxOsVersionLength = 50;
  static const int maxAppVersionLength = 50;

  final DeviceIdentity _deviceIdentity;
  final String Function() _apiBaseUrlProvider;

  Map<String, String>? _cachedHeaders;
  Future<Map<String, String>>? _inFlightHeaders;

  /// Strips non-ASCII / control characters so Dio never rejects header values,
  /// trims surrounding whitespace, and caps to [maxLength].
  static String sanitizeHeaderValue(String value, int maxLength) {
    if (maxLength <= 0 || value.isEmpty) return '';
    final asciiOnly = value
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (asciiOnly.length <= maxLength) return asciiOnly;
    return asciiOnly.substring(0, maxLength).trimRight();
  }

  /// Formats OS version to match `Android 15` / `iOS 18.5` when available.
  static String formatOsVersion(String platform, String osVersion) {
    final cleanOs = osVersion.trim();
    if (cleanOs.isEmpty || cleanOs.toLowerCase() == DeviceIdentity.unknownValue) {
      return DeviceIdentity.unknownValue;
    }
    if ((platform == 'Android' || platform == 'iOS') &&
        !cleanOs.toLowerCase().startsWith('${platform.toLowerCase()} ')) {
      return '$platform $cleanOs';
    }
    return cleanOs;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_shouldAttachHeaders(options)) {
      final headers = await _getHeadersSafe();
      headers.forEach((key, value) {
        if (value.isNotEmpty && !options.headers.containsKey(key)) {
          options.headers[key] = value;
        }
      });
    }
    handler.next(options);
  }

  bool _shouldAttachHeaders(RequestOptions options) {
    final requestHost = options.uri.host.trim().toLowerCase();
    if (requestHost.isEmpty) return false;
    final baseUri = Uri.tryParse(
      options.baseUrl.isNotEmpty ? options.baseUrl : _apiBaseUrlProvider(),
    );
    final apiHost = (baseUri?.host ?? '').trim().toLowerCase();
    return apiHost.isNotEmpty && requestHost == apiHost;
  }

  Future<Map<String, String>> _getHeadersSafe() {
    final cached = _cachedHeaders;
    if (cached != null) {
      return Future<Map<String, String>>.value(cached);
    }
    return _inFlightHeaders ??= _loadHeaders().whenComplete(() {
      _inFlightHeaders = null;
    });
  }

  Future<Map<String, String>> _loadHeaders() async {
    try {
      final info = await _deviceIdentity.getDeviceInfo().timeout(
        const Duration(seconds: 2),
      );
      final headers = <String, String>{
        'X-Device-Id': sanitizeHeaderValue(info.deviceId, maxDeviceIdLength),
        'X-Device-Model': sanitizeHeaderValue(
          info.deviceModel,
          maxDeviceModelLength,
        ),
        'X-Platform': sanitizeHeaderValue(info.platform, maxPlatformLength),
        'X-OS-Version': sanitizeHeaderValue(
          formatOsVersion(info.platform, info.osVersion),
          maxOsVersionLength,
        ),
        'X-App-Version': sanitizeHeaderValue(
          info.appVersion,
          maxAppVersionLength,
        ),
      }..removeWhere((_, value) => value.isEmpty);

      if (headers.isNotEmpty) {
        _cachedHeaders = Map<String, String>.unmodifiable(headers);
      }
      return headers;
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'DeviceHeadersInterceptor._loadHeaders failed',
      );
      return const <String, String>{};
    }
  }
}
