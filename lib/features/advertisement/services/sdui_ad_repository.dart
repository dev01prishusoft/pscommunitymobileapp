import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import '../models/sdui_ad_model.dart';
import '../models/sdui_screen_config.dart';
import 'sdui_payload_normalizer.dart';

/// Fetches SDUI advertisement payloads (`designJson.phone`) and screen placement
/// configs directly from the backend API.
class SduiAdRepository {
  final ApiClient? _apiClient;

  SduiAdRepository(this._apiClient);

  Future<List<SduiAdModel>> fetchAdsByPlacement(
    String placementCode, {
    int limit = 5,
  }) async {
    final normalizedCode = placementCode.trim().toLowerCase();
    if (normalizedCode.isEmpty || _apiClient == null) return const [];

    try {
      final url = ApiEndpoints.advertisementsByPlacement(
        normalizedCode,
        limit: limit,
      );
      final response = await _apiClient.get(url);
      if (response.statusCode == 200 && response.data != null) {
        final bundle = SduiPayloadNormalizer.normalize(response.data);
        final matched = bundle.adsByPlacement[normalizedCode];
        if (matched != null && matched.isNotEmpty) {
          return matched.take(limit).toList();
        }
        return bundle.adsByPlacement.values
            .expand((list) => list)
            .take(limit)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<Map<String, SduiScreenPlacementConfig>> fetchScreenConfigs() async {
    if (_apiClient == null) return const {};
    try {
      final response = await _apiClient.get(
        ApiEndpoints.advertisementScreenConfig,
      );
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
    if (_apiClient == null) return;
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
