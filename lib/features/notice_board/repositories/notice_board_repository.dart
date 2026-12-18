import 'package:dio/dio.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/models/notification_group_model.dart'
    as group_model;
import 'package:pscommunitymobileapp/core/models/notification_mobile_list_model.dart'
    as list_model;
import 'package:pscommunitymobileapp/core/models/notification_pagesource_model.dart'
    as pagesource_model;
import 'package:pscommunitymobileapp/core/models/notification_type_model.dart'
    as type_model;

abstract class NoticeBoardRepository {
  Future<Result<List<type_model.Data>>> getNotificationTypes({
    int? samajId,
    CancelToken? cancelToken,
  });

  Future<Result<List<group_model.Data>>> getNotificationGroups({
    int? samajId,
    CancelToken? cancelToken,
  });

  Future<Result<List<pagesource_model.Data>>> getPageSources({
    CancelToken? cancelToken,
  });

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
  });

  Future<Result<list_model.Notifications?>> getNoticeById(
    int id, {
    CancelToken? cancelToken,
  });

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
  });

  Future<Result<int>> sendNoticeNow(
    int id, {
    CancelToken? cancelToken,
  });

  Future<Result<bool>> deleteNotice(
    int id, {
    CancelToken? cancelToken,
  });

  Future<Result<bool>> markChannelNoticesRead(
    List<int> noticeIds, {
    CancelToken? cancelToken,
  });

  Future<Result<bool>> deleteChannelNotice(
    int id, {
    CancelToken? cancelToken,
  });
}
