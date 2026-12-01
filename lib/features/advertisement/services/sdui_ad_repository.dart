import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import '../models/sdui_ad_model.dart';
import '../models/sdui_screen_config.dart';

/// Fetches SDUI advertisement payloads and screen placement configs.
/// While backend APIs are not ready, [useMockJsonAsset] loads from
/// `assets/config/sdui_ads_mock.json`. Flip it to `false` once APIs are live.
class SduiAdRepository {
  static const bool useMockJsonAsset = true;
  static const String _mockAssetPath = 'assets/config/sdui_ads_mock.json';

  final ApiClient? _apiClient;
  Map<String, dynamic>? _cachedMockData;

  SduiAdRepository(this._apiClient);

  Future<Map<String, dynamic>> _loadMockJson() async {
    if (_cachedMockData != null) return _cachedMockData!;
    try {
      final raw = await rootBundle.loadString(_mockAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _cachedMockData = decoded;
        return decoded;
      }
    } catch (_) {}
    return const {};
  }

  Future<List<SduiAdModel>> fetchAdsByPlacement(
    String placementCode, {
    int limit = 5,
  }) async {
    final normalizedCode = placementCode.trim().toLowerCase();
    if (useMockJsonAsset) {
      final mock = await _loadMockJson();
      final placements = mock['placements'];
      if (placements is Map<String, dynamic>) {
        final rawList = placements[normalizedCode];
        if (rawList is List) {
          return rawList
              .whereType<Map<String, dynamic>>()
              .map(SduiAdModel.fromJson)
              .take(limit)
              .toList();
        }
      }
      return const [];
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
        final raw = response.data;
        final List<dynamic> list = raw is List
            ? raw
            : (raw is Map<String, dynamic> && raw['data'] is List
                ? raw['data'] as List<dynamic>
                : const []);
        return list
            .whereType<Map<String, dynamic>>()
            .map(SduiAdModel.fromJson)
            .toList();
      }
    } catch (_) {
      // Gracefully fall back to empty list so screens never break
    }
    return const [];
  }

  Future<Map<String, SduiScreenPlacementConfig>> fetchScreenConfigs() async {
    if (useMockJsonAsset) {
      final mock = await _loadMockJson();
      final rawConfigs = mock['screenConfigs'];
      if (rawConfigs is List) {
        final map = <String, SduiScreenPlacementConfig>{};
        for (final item in rawConfigs.whereType<Map<String, dynamic>>()) {
          final cfg = SduiScreenPlacementConfig.fromJson(item);
          if (cfg.route.isNotEmpty) {
            map[cfg.route] = cfg;
          }
        }
        return map;
      }
      return const {};
    }

    if (_apiClient == null) return const {};
    try {
      final response = await _apiClient.get(ApiEndpoints.advertisementScreenConfig);
      if (response.statusCode == 200 && response.data != null) {
        final raw = response.data;
        final List<dynamic> items = raw is List
            ? raw
            : (raw is Map<String, dynamic> && raw['data'] is List
                ? raw['data'] as List<dynamic>
                : const []);
        final map = <String, SduiScreenPlacementConfig>{};
        for (final item in items.whereType<Map<String, dynamic>>()) {
          final cfg = SduiScreenPlacementConfig.fromJson(item);
          if (cfg.route.isNotEmpty) {
            map[cfg.route] = cfg;
          }
        }
        return map;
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
