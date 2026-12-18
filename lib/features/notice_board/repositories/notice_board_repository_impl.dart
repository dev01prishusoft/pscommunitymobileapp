import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/models/notification_group_model.dart'
    as group_model;
import 'package:pscommunitymobileapp/core/models/notification_mobile_list_model.dart'
    as list_model;
import 'package:pscommunitymobileapp/core/models/notification_pagesource_model.dart'
    as pagesource_model;
import 'package:pscommunitymobileapp/core/models/notification_type_model.dart'
    as type_model;
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/network/network_exception_mapper.dart';
import 'package:pscommunitymobileapp/features/notice_board/repositories/notice_board_repository.dart';

class NoticeBoardRepositoryImpl implements NoticeBoardRepository {
  NoticeBoardRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Result<List<type_model.Data>>> getNotificationTypes({
    int? samajId,
    CancelToken? cancelToken,
  }) async {
    final result = await _apiClient.getParsed<List<type_model.Data>>(
      ApiEndpoints.notificationTypeDropdown,
      queryParameters: samajId != null ? {'samajId': samajId} : null,
      cancelToken: cancelToken,
      fromJsonT: (json) {
        if (json is! List) return [];
        return json
            .whereType<Map<String, dynamic>>()
            .map(type_model.Data.fromJson)
            .toList();
      },
    );
    return switch (result) {
      Success(:final data) => Success(data.data ?? []),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<List<group_model.Data>>> getNotificationGroups({
    int? samajId,
    CancelToken? cancelToken,
  }) async {
    final result = await _apiClient.getParsed<List<group_model.Data>>(
      ApiEndpoints.notificationGroupDropdown,
      queryParameters: samajId != null ? {'samajId': samajId} : null,
      cancelToken: cancelToken,
      fromJsonT: (json) {
        if (json is! List) return [];
        return json
            .whereType<Map<String, dynamic>>()
            .map(group_model.Data.fromJson)
            .toList();
      },
    );
    return switch (result) {
      Success(:final data) => Success(data.data ?? []),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<List<pagesource_model.Data>>> getPageSources({
    CancelToken? cancelToken,
  }) async {
    final result = await _apiClient.getParsed<List<pagesource_model.Data>>(
      ApiEndpoints.pageSourcesDropdown,
      cancelToken: cancelToken,
      fromJsonT: (json) {
        if (json is! List) return [];
        return json
            .whereType<Map<String, dynamic>>()
            .map(pagesource_model.Data.fromJson)
            .toList();
      },
    );
    return switch (result) {
      Success(:final data) => Success(data.data ?? []),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<list_model.NotificationMobileListModel>> getNoticeList({
    int page = 1,
    int pageSize = 10,
    String? search,
    String? sortBy,
    String? sortDirection,
    int? notificationTypeId,
    String? status,
    bool isMobileChannel = false,
    CancelToken? cancelToken,
  }) async {
    final endpoint = isMobileChannel
        ? ApiEndpoints.communityNoticeMobileList
        : ApiEndpoints.communityNoticeList;
    final query = <String, dynamic>{
      'Page': page,
      'PageSize': pageSize,
      'SortBy': 'sentAt',
      'SortDirection': 'desc',
    };
    if (search != null && search.trim().isNotEmpty) {
      query['Search'] = search.trim();
    }
    if (notificationTypeId != null && notificationTypeId > 0) {
      query['notificationTypeId'] = notificationTypeId;
    }
    if (status != null && status.trim().isNotEmpty) {
      query['status'] = status.trim();
    }

    try {
      if (isMobileChannel) {
        debugPrint('[NoticeChannel] URL: $endpoint');
        debugPrint('[NoticeChannel] Request Params: $query');
      }
      final response = await _apiClient.get(
        endpoint,
        queryParameters: query,
        cancelToken: cancelToken,
      );
      final raw = response.data;
      if (isMobileChannel) {
        debugPrint(
          '[NoticeChannel] Response (${response.statusCode}): ${raw is Map || raw is List ? jsonEncode(raw) : raw}',
        );
      }

      if (raw is! Map<String, dynamic>) {
        return Error(ServerFailure('Invalid response format'));
      }
      if (raw['succeeded'] != true) {
        final msg = raw['message']?.toString() ?? 'Server error occurred';
        return Error(ServerFailure(msg));
      }

      final model = raw['data'] is Map<String, dynamic>
          ? list_model.NotificationMobileListModel.fromJson(raw)
          : list_model.NotificationMobileListModel(
              data: list_model.Data.fromJson(raw),
            );

      return Success(model);
    } catch (e) {
      if (isMobileChannel) {
        debugPrint('[NoticeChannel] Error: $e');
      }
      return Error(NetworkExceptionMapper.map(e));
    }
  }

  @override
  Future<Result<list_model.Notifications?>> getNoticeById(
    int id, {
    CancelToken? cancelToken,
  }) async {
    final result = await _apiClient.getParsed<list_model.Notifications>(
      ApiEndpoints.communityNoticeDetail(id),
      cancelToken: cancelToken,
      fromJsonT: (json) {
        if (json is Map<String, dynamic>) {
          return list_model.Notifications.fromJson(json);
        }
        throw ServerFailure('Invalid notice detail response');
      },
    );
    return switch (result) {
      Success(:final data) => Success(data.data),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<int>> upsertNotice({
    required int communityNoticeId,
    required int notificationTypeId,
    String? pageSource,
    required int notificationGroupId,
    required bool isImmediate,
    DateTime? scheduleDateTime,
    required String title,
    required String description,
    List<String> existingImagePaths = const [],
    List<String> newImageFilePaths = const [],
    CancelToken? cancelToken,
  }) async {
    final fields = <String, dynamic>{
      'CommunityNoticeId': communityNoticeId,
      'NotificationTypeId': notificationTypeId,
      'NotificationGroupId': notificationGroupId,
      'IsImmediate': isImmediate,
      'Title': title.trim(),
      'Description': description,
      'PageSource': (pageSource != null && pageSource.trim().isNotEmpty)
          ? pageSource.trim()
          : '',
    };

    if (!isImmediate && scheduleDateTime != null) {
      fields['ScheduleDateTime'] = DateFormat(
        'dd-MM-yyyy HH:mm:ss',
      ).format(scheduleDateTime);
    }

    if (communityNoticeId > 0 || existingImagePaths.isNotEmpty) {
      fields['ExistingImagePathsJson'] = jsonEncode(existingImagePaths);
    }

    final formData = FormData.fromMap(fields);

    for (final filePath in newImageFilePaths) {
      final cleanPath = filePath.trim();
      if (cleanPath.isEmpty) continue;
      final fileName = cleanPath.split(RegExp(r'[/\\]')).last;
      formData.files.add(
        MapEntry(
          'Images',
          await MultipartFile.fromFile(cleanPath, filename: fileName),
        ),
      );
    }

    final result = await _apiClient.postParsed<int>(
      ApiEndpoints.communityNoticeUpsert,
      data: formData,
      cancelToken: cancelToken,
      options: Options(contentType: 'multipart/form-data'),
      fromJsonT: (json) => (json as num?)?.toInt() ?? 0,
    );
    return switch (result) {
      Success(:final data) => Success(data.data ?? 0),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<int>> sendNoticeNow(int id, {CancelToken? cancelToken}) async {
    final result = await _apiClient.postParsed<int>(
      ApiEndpoints.communityNoticeSendNow(id),
      cancelToken: cancelToken,
      fromJsonT: (json) => (json as num?)?.toInt() ?? id,
    );
    return switch (result) {
      Success(:final data) => Success(data.data ?? id),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<bool>> deleteNotice(int id, {CancelToken? cancelToken}) async {
    try {
      final response = await _apiClient.delete(
        ApiEndpoints.communityNoticeDelete(id),
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body is Map<String, dynamic> && body['succeeded'] != true) {
        return Error(
          ServerFailure(
            body['message']?.toString() ?? 'Failed to delete notice',
          ),
        );
      }
      return const Success(true);
    } catch (e) {
      return Error(NetworkExceptionMapper.map(e));
    }
  }

  @override
  Future<Result<bool>> markChannelNoticesRead(
    List<int> noticeIds, {
    CancelToken? cancelToken,
  }) async {
    final ids = noticeIds.where((id) => id > 0).toSet().toList();
    if (ids.isEmpty) return const Success(true);

    final url = ApiEndpoints.communityNoticeMemberRead;
    final body = <String, dynamic>{'notificationId': ids.join(',')};

    try {
      final response = await _apiClient.post(
        url,
        data: body,
        cancelToken: cancelToken,
      );
      final resBody = response.data;
      if (resBody is Map<String, dynamic> && resBody['succeeded'] == false) {
        return Error(
          ServerFailure(
            resBody['message']?.toString() ?? 'Failed to mark notices as read',
          ),
        );
      }
      return const Success(true);
    } catch (e) {
      return Error(NetworkExceptionMapper.map(e));
    }
  }

  @override
  Future<Result<bool>> deleteChannelNotice(
    int id, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _apiClient.delete(
        '${ApiEndpoints.communityNoticeMemberDelete}?id=$id',
        cancelToken: cancelToken,
      );
      final body = response.data;
      if (body is Map<String, dynamic> && body['succeeded'] != true) {
        return Error(
          ServerFailure(
            body['message']?.toString() ?? 'Failed to delete notice',
          ),
        );
      }
      return const Success(true);
    } catch (e) {
      return Error(NetworkExceptionMapper.map(e));
    }
  }
}
