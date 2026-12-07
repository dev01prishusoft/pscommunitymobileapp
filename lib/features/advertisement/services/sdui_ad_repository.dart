import 'package:dio/dio.dart';
import 'package:pscommunitymobileapp/core/models/ads_screen_config_model.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import '../models/advertisement_tracking_event.dart';
import '../models/sdui_ad_model.dart';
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
        final bundle = SduiPayloadNormalizer.normalize(
          response.data,
          fallbackPlacement: normalizedCode,
        );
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

  Future<({List<SduiAdModel> items, int totalPages})> fetchAdvertisementList({
    int page = 1,
    int pageSize = 20,
  }) async {
    if (_apiClient == null)
      return (items: const <SduiAdModel>[], totalPages: 1);
    try {
      final response = await _apiClient.get(
        ApiEndpoints.advertisementList,
        queryParameters: {'page': page, 'pageSize': pageSize},
      );

      final body = response.data;
      if (response.statusCode == 200 && body is Map<String, dynamic>) {
        final dataObj = body['data'];
        List<dynamic> list = const [];
        int totalPages = 1;

        if (dataObj is Map<String, dynamic>) {
          list =
              (dataObj['items'] ?? dataObj['data'] ?? dataObj['advertisements'])
                  as List<dynamic>? ??
              const [];
          final size =
              (dataObj['pageSize'] ?? dataObj['size']) as int? ?? pageSize;
          final totalRecords =
              (dataObj['totalRecords'] ?? dataObj['totalCount']) as int? ??
              list.length;
          totalPages =
              (dataObj['totalPages'] ??
                      (size > 0 ? (totalRecords / size).ceil() : 1))
                  as int? ??
              1;
        } else if (dataObj is List) {
          list = dataObj;
        } else if (body['items'] is List) {
          list = body['items'] as List<dynamic>;
          final size = (body['pageSize'] ?? body['size']) as int? ?? pageSize;
          final totalRecords =
              (body['totalRecords'] ?? body['totalCount']) as int? ??
              list.length;
          totalPages =
              (body['totalPages'] ??
                      (size > 0 ? (totalRecords / size).ceil() : 1))
                  as int? ??
              1;
        }

        final ads = list
            .whereType<Map<String, dynamic>>()
            .map(SduiPayloadNormalizer.normalizeSingleAd)
            .where(
              (ad) =>
                  ad.root.type != 'sized_box' || ad.root.children.isNotEmpty,
            )
            .toList();

        return (items: ads, totalPages: totalPages < 1 ? 1 : totalPages);
      }
    } catch (_) {}
    return (items: const <SduiAdModel>[], totalPages: 1);
  }

  Future<AdsScreenConfigModel?> fetchScreenConfigs() async {
    if (_apiClient == null) return null;
    try {
      final response = await _apiClient.get(
        ApiEndpoints.advertisementScreenConfig,
      );
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return AdsScreenConfigModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      if (response.statusCode == 200 && response.data is Map) {
        return AdsScreenConfigModel.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }
    } catch (_) {}
    return null;
  }

  Future<bool> trackBatchEvents(List<AdvertisementTrackingEvent> events) async {
    if (_apiClient == null || events.isEmpty) return true;
    final url = ApiEndpoints.advertisementBatchEvents;
    final body = {'events': events.map((e) => e.toJson()).toList()};
    try {
      final response = await _apiClient.post(
        url,
        data: body,
        options: Options(extra: {'skipErrorScreen': true, 'silent': true}),
      );
      final code = response.statusCode ?? 200;
      return code >= 200 && code < 300;
    } catch (e) {
      return false;
    }
  }
}
