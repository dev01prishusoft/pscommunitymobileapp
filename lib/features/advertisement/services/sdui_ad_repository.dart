import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import '../models/sdui_ad_model.dart';
import '../models/sdui_screen_config.dart';
import 'sdui_payload_normalizer.dart';

/// Fetches SDUI advertisement payloads and screen placement configs.
/// Uses [SduiPayloadNormalizer] so ANY backend/mock JSON shape (Canvas coordinates,
/// Atomic SDUI tree, or multi-placement bundle) renders seamlessly.
class SduiAdRepository {
  static const bool useMockJsonAsset = true;
  static const String _mockAssetPath = 'assets/config/sdui_ads_mock.json';

  final ApiClient? _apiClient;
  NormalizedSduiBundle? _cachedMockBundle;

  SduiAdRepository(this._apiClient);

  Future<NormalizedSduiBundle> _loadMockBundle() async {
    if (_cachedMockBundle != null) return _cachedMockBundle!;
    try {
      final raw = await rootBundle.loadString(_mockAssetPath);
      final decoded = jsonDecode(raw);
      _cachedMockBundle = SduiPayloadNormalizer.normalize(decoded);
      return _cachedMockBundle!;
    } catch (_) {
      return const NormalizedSduiBundle();
    }
  }

  Future<List<SduiAdModel>> fetchAdsByPlacement(
    String placementCode, {
    int limit = 5,
  }) async {
    final normalizedCode = placementCode.trim().toLowerCase();
    if (useMockJsonAsset) {
      final bundle = await _loadMockBundle();
      final ads = bundle.adsByPlacement[normalizedCode] ?? const [];
      return ads.take(limit).toList();
    }

    if (_apiClient == null) return const [];
    try {
      final response = await _apiClient.get(
        ApiEndpoints.advertisementList,
        queryParameters: {
          'placement': normalizedCode,
          'limit': limit,
          'sdui': true,
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final bundle = SduiPayloadNormalizer.normalize(response.data);
        final matched = bundle.adsByPlacement[normalizedCode];
        if (matched != null && matched.isNotEmpty) {
          return matched.take(limit).toList();
        }
        // Fallback if backend returned a single un-keyed ad object for this request
        return bundle.adsByPlacement.values
            .expand((list) => list)
            .take(limit)
            .toList();
      }
    } catch (_) {
      // Gracefully fall back to empty list so screens never break
    }
    return const [];
  }

  Future<Map<String, SduiScreenPlacementConfig>> fetchScreenConfigs() async {
    if (useMockJsonAsset) {
      final bundle = await _loadMockBundle();
      return bundle.screenConfigs;
    }

    if (_apiClient == null) return const {};
    try {
      final response =
          await _apiClient.get(ApiEndpoints.advertisementScreenConfig);
      if (response.statusCode == 200 && response.data != null) {
        final bundle = SduiPayloadNormalizer.normalize(response.data);
        return bundle.screenConfigs;
      }
    } catch (_) {}
    return const {};
  }

  Future<void> trackEvent({
    required String eventType,
    required SduiAdModel ad,
    String? source,
  }) async {
    if (useMockJsonAsset || _apiClient == null) return;
    final endpoint = eventType == 'impression'
        ? (ad.tracking.impressionUrl ?? '/api/v1/ads/track/impression')
        : (ad.tracking.clickUrl ?? '/api/v1/ads/track/click');
    try {
      await _apiClient.post(
        endpoint,
        data: {
          'adId': ad.adId,
          'placementCode': ad.placementCode,
          'eventType': eventType,
          if (source != null) 'source': source,
          if (ad.tracking.trackingToken != null)
            'trackingToken': ad.tracking.trackingToken,
        },
      );
    } catch (_) {}
  }
}
