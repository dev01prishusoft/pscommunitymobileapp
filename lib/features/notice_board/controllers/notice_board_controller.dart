import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/notification_group_model.dart'
    as group_model;
import 'package:pscommunitymobileapp/core/models/notification_mobile_list_model.dart'
    as list_model;
import 'package:pscommunitymobileapp/core/models/notification_pagesource_model.dart'
    as pagesource_model;
import 'package:pscommunitymobileapp/core/models/notification_type_model.dart'
    as type_model;
import 'package:pscommunitymobileapp/core/widgets/app_snackbar.dart';
import 'package:pscommunitymobileapp/features/home/controllers/home_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/repositories/notice_board_repository.dart';

class NoticeBoardController extends GetxController {
  NoticeBoardController(this._repository);

  final NoticeBoardRepository _repository;

  static const int defaultPageSize = 10;

  /// Formats [dt] using the device's 24-hour or 12-hour clock setting
  /// consistently across Notice Board, Create/Edit Notice, Preview, and Channel.
  static String formatDateTime(BuildContext context, DateTime dt) {
    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    final pattern = use24Hour ? 'dd/MM/yyyy HH:mm' : 'dd/MM/yyyy hh:mm a';
    return DateFormat(pattern).format(dt);
  }

  bool isChannelScreenOpen = false;
  bool isBoardScreenOpen = false;
  final Set<int> _markedReadIds = <int>{};

  // Dropdown master data
  final RxList<type_model.Data> notificationTypes = <type_model.Data>[].obs;
  final RxList<group_model.Data> notificationGroups = <group_model.Data>[].obs;
  final RxList<pagesource_model.Data> pageSources =
      <pagesource_model.Data>[].obs;
  final RxBool isDropdownsLoading = false.obs;

  // Notice Board (all / published / scheduled) state + pagination
  final RxList<list_model.Notifications> notices =
      <list_model.Notifications>[].obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasNextPage = false.obs;
  final RxInt totalCount = 0.obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxString errorMessage = ''.obs;

  final RxnInt selectedNotificationTypeId = RxnInt();
  final RxString selectedStatus = 'all'.obs; // 'all' | 'sent' | 'scheduled'
  final RxString searchQuery = ''.obs;

  // Community Notice Channel (published only) state + pagination
  final RxList<list_model.Notifications> channelNotices =
      <list_model.Notifications>[].obs;
  final RxInt channelPage = 1.obs;
  final RxBool channelHasNextPage = false.obs;
  final RxInt channelTotalCount = 0.obs;
  final RxBool isChannelLoading = false.obs;
  final RxBool isChannelLoadingMore = false.obs;
  final RxString channelErrorMessage = ''.obs;

  final RxnInt channelTypeFilterId = RxnInt();
  final RxString channelSearchQuery = ''.obs;

  final RxBool isSubmitting = false.obs;

  CancelToken? _listCancelToken;
  CancelToken? _channelCancelToken;

  @override
  void onInit() {
    super.onInit();
    unawaited(loadDropdowns());
    unawaited(fetchNotices(refresh: true));
  }

  @override
  void onClose() {
    _listCancelToken?.cancel();
    _channelCancelToken?.cancel();
    super.onClose();
  }

  Future<void> loadDropdowns({bool force = false}) async {
    if (isDropdownsLoading.value) return;
    if (!force &&
        notificationTypes.isNotEmpty &&
        notificationGroups.isNotEmpty &&
        pageSources.isNotEmpty) {
      return;
    }

    isDropdownsLoading.value = true;
    try {
      final results = await Future.wait([
        _repository.getNotificationTypes(),
        _repository.getNotificationGroups(),
        _repository.getPageSources(),
      ]);

      final typesRes = results[0] as Result<List<type_model.Data>>;
      final groupsRes = results[1] as Result<List<group_model.Data>>;
      final pagesRes = results[2] as Result<List<pagesource_model.Data>>;
      if (typesRes case Success(:final data)) {
        notificationTypes.assignAll(data);
      }
      if (groupsRes case Success(:final data)) {
        notificationGroups.assignAll(data);
      }
      if (pagesRes case Success(:final data)) {
        pageSources.assignAll(data);
      }
    } finally {
      isDropdownsLoading.value = false;
    }
  }

  type_model.Data? typeById(int id) {
    for (final t in notificationTypes) {
      if (t.id == id) return t;
    }
    return null;
  }

  Color colorForType(int typeId, {String? fallbackHex}) {
    final found = typeById(typeId);
    if (found != null) return type_model.parseNoticeColor(found.color);
    return type_model.parseNoticeColor(fallbackHex);
  }

  Future<void> fetchNotices({bool refresh = true}) async {
    if (refresh) {
      if (isLoading.value) return;
      _listCancelToken?.cancel();
      _listCancelToken = CancelToken();
      isLoading.value = true;
      errorMessage.value = '';
      currentPage.value = 1;
    } else {
      if (isLoadingMore.value || isLoading.value || !hasNextPage.value) return;
      isLoadingMore.value = true;
      currentPage.value = currentPage.value + 1;
    }

    try {
      final result = await _repository.getNoticeList(
        page: currentPage.value,
        pageSize: defaultPageSize,
        search: searchQuery.value,
        notificationTypeId: selectedNotificationTypeId.value,
        status: selectedStatus.value == 'all' ? null : selectedStatus.value,
        cancelToken: _listCancelToken,
      );

      switch (result) {
        case Success(:final data):
          final items =
              data.data?.notifications ?? <list_model.Notifications>[];
          if (refresh) {
            notices.assignAll(items);
          } else {
            final existingIds = notices.map((e) => e.id).toSet();
            notices.addAll(items.where((e) => !existingIds.contains(e.id)));
          }
          hasNextPage.value = data.data?.pagination?.canLoadMore ?? false;
          totalCount.value =
              data.data?.totalCount ??
              data.data?.pagination?.totalCount ??
              items.length;
          errorMessage.value = '';
        case Error(:final failure):
          if (!refresh && currentPage.value > 1) {
            currentPage.value = currentPage.value - 1;
          }
          errorMessage.value = failure.message;
      }
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  Future<void> loadMoreNotices() => fetchNotices(refresh: false);

  Future<void> refreshNotices() async {
    await Future.wait([loadDropdowns(force: true), fetchNotices(refresh: true)]);
  }

  void setCategoryFilter(int? typeId) {
    selectedNotificationTypeId.value = typeId;
    unawaited(fetchNotices(refresh: true));
  }

  void setStatusFilter(String status) {
    selectedStatus.value = status;
    unawaited(fetchNotices(refresh: true));
  }

  void setSearchQuery(String q) {
    searchQuery.value = q.trim();
    unawaited(fetchNotices(refresh: true));
  }

  Future<void> fetchChannelNotices({bool refresh = true}) async {
    if (refresh) {
      if (isChannelLoading.value) return;
      _channelCancelToken?.cancel();
      _channelCancelToken = CancelToken();
      isChannelLoading.value = true;
      channelErrorMessage.value = '';
      channelPage.value = 1;
    } else {
      if (isChannelLoadingMore.value ||
          isChannelLoading.value ||
          !channelHasNextPage.value) {
        return;
      }
      isChannelLoadingMore.value = true;
      channelPage.value = channelPage.value + 1;
    }

    try {
      final result = await _repository.getNoticeList(
        page: channelPage.value,
        pageSize: defaultPageSize,
        search: channelSearchQuery.value,
        notificationTypeId: channelTypeFilterId.value,
        status: 'sent',
        isMobileChannel: true,
        cancelToken: _channelCancelToken,
      );

      switch (result) {
        case Success(:final data):
          final items =
              data.data?.notifications ?? <list_model.Notifications>[];
          if (refresh) {
            channelNotices.assignAll(items);
          } else {
            final existingIds = channelNotices
                .map((e) => e.memberNotificationId ?? e.id)
                .toSet();
            channelNotices.addAll(
              items.where(
                (e) => !existingIds.contains(e.memberNotificationId ?? e.id),
              ),
            );
          }
          channelHasNextPage.value =
              data.data?.pagination?.canLoadMore ?? false;
          channelTotalCount.value =
              data.data?.totalCount ??
              data.data?.pagination?.totalCount ??
              items.length;
          channelErrorMessage.value = '';
          if (isChannelScreenOpen) {
            final idsToMark = items
                .map((e) => e.memberNotificationId ?? 0)
                .where((id) => id > 0 && !_markedReadIds.contains(id))
                .toList();
            if (idsToMark.isNotEmpty) {
              unawaited(_markChannelNoticesRead(idsToMark));
            }
          }
        case Error(:final failure):
          if (!refresh && channelPage.value > 1) {
            channelPage.value = channelPage.value - 1;
          }
          channelErrorMessage.value = failure.message;
      }
    } finally {
      isChannelLoading.value = false;
      isChannelLoadingMore.value = false;
    }
  }

  Future<void> loadMoreChannelNotices() => fetchChannelNotices(refresh: false);

  Future<void> _markChannelNoticesRead(List<int> ids) async {
    _markedReadIds.addAll(ids);
    final result = await _repository.markChannelNoticesRead(ids);
    if (result is Success<bool>) {
      if (Get.isRegistered<HomeController>()) {
        unawaited(Get.find<HomeController>().fetchUnreadNotificationCount());
      }
    } else {
      _markedReadIds.removeAll(ids);
    }
  }

  void resetChannelReadTracking() {
    _markedReadIds.clear();
  }

  void applyChannelFilters({int? typeId, String? search}) {
    channelTypeFilterId.value = typeId;
    channelSearchQuery.value = (search ?? '').trim();
    unawaited(fetchChannelNotices(refresh: true));
  }

  void _showToast(String message, {bool isError = false}) {
    PSDelightToastBar(
      builder: (_) => ToastCard(title: message, isErrorMessage: isError),
    ).show();
  }

  Future<list_model.Notifications?> getNoticeDetails(int id) async {
    final result = await _repository.getNoticeById(id);
    return switch (result) {
      Success(:final data) => data,
      Error(:final failure) => () {
        _showToast(failure.message, isError: true);
        return null;
      }(),
    };
  }

  Future<bool> upsertNotice({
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
  }) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;
    try {
      final result = await _repository.upsertNotice(
        communityNoticeId: communityNoticeId,
        notificationTypeId: notificationTypeId,
        pageSource: pageSource,
        notificationGroupId: notificationGroupId,
        isImmediate: isImmediate,
        scheduleDateTime: scheduleDateTime,
        title: title,
        description: description,
        existingImagePaths: existingImagePaths,
        newImageFilePaths: newImageFilePaths,
      );
      switch (result) {
        case Success():
          unawaited(fetchNotices(refresh: true));
          unawaited(fetchChannelNotices(refresh: true));
          return true;
        case Error(:final failure):
          _showToast(failure.message, isError: true);
          return false;
      }
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> sendNoticeNow(list_model.Notifications notice) async {
    final result = await _repository.sendNoticeNow(notice.id);
    switch (result) {
      case Success():
        _showToast(LK.notice_published_success.tr);
        unawaited(fetchNotices(refresh: true));
        unawaited(fetchChannelNotices(refresh: true));
        return true;
      case Error(:final failure):
        _showToast(failure.message, isError: true);
        return false;
    }
  }

  Future<bool> deleteNotice(int id) async {
    final result = await _repository.deleteNotice(id);
    switch (result) {
      case Success():
        notices.removeWhere((n) => n.id == id);
        channelNotices.removeWhere((n) => n.id == id);
        if (totalCount.value > 0) totalCount.value--;
        if (channelTotalCount.value > 0) channelTotalCount.value--;
        _showToast(LK.notice_deleted_success.tr);
        return true;
      case Error(:final failure):
        _showToast(failure.message, isError: true);
        return false;
    }
  }

  Future<bool> deleteChannelNotice(int memberNotificationId) async {
    if (memberNotificationId <= 0) return false;
    final result = await _repository.deleteChannelNotice(memberNotificationId);
    switch (result) {
      case Success():
        channelNotices.removeWhere(
          (n) => (n.memberNotificationId ?? n.id) == memberNotificationId,
        );
        if (channelTotalCount.value > 0) channelTotalCount.value--;
        if (Get.isRegistered<HomeController>()) {
          unawaited(Get.find<HomeController>().fetchUnreadNotificationCount());
        }
        _showToast(LK.notice_channel_deleted_success.tr);
        return true;
      case Error(:final failure):
        _showToast(failure.message, isError: true);
        return false;
    }
  }
}
