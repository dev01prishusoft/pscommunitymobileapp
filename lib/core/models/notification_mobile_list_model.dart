import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/notification_type_model.dart'
    as type_model;

class NotificationMobileListModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  Data? data;

  NotificationMobileListModel({
    this.statusCode,
    this.succeeded,
    this.message,
    this.data,
  });

  NotificationMobileListModel.fromJson(Map<String, dynamic> json) {
    statusCode = json['statusCode'];
    succeeded = json['succeeded'];
    message = json['message'];
    data = json['data'] != null ? new Data.fromJson(json['data']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['statusCode'] = this.statusCode;
    data['succeeded'] = this.succeeded;
    data['message'] = this.message;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class Data {
  int? totalCount;
  int? unreadCount;
  List<Notifications>? notifications;
  Pagination? pagination;

  Data({
    this.totalCount,
    this.unreadCount,
    this.notifications,
    this.pagination,
  });

  Data.fromJson(Map<String, dynamic> json) {
    totalCount = json['totalCount'];
    unreadCount = json['unreadCount'];
    final rawList = json['notifications'] ?? json['data'];
    if (rawList is List) {
      notifications = <Notifications>[];
      for (final v in rawList) {
        if (v is Map<String, dynamic>) {
          notifications!.add(Notifications.fromJson(v));
        }
      }
    }
    pagination = json['pagination'] != null
        ? Pagination.fromJson(json['pagination'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['totalCount'] = this.totalCount;
    data['unreadCount'] = this.unreadCount;
    if (this.notifications != null) {
      data['notifications'] = this.notifications!
          .map((v) => v.toJson())
          .toList();
    }
    if (this.pagination != null) {
      data['pagination'] = this.pagination!.toJson();
    }
    return data;
  }
}

class Notifications {
  int? memberNotificationId;
  int? memberId;
  int? communityNoticeId;
  int? notificationTypeId;
  String? notificationTypeName;
  String? notificationTypeColor;
  String? title;
  List<String>? imagePaths;
  String? description;
  String? message;
  String? sendTime;
  dynamic pageSource;
  dynamic pageText;
  bool? isRead;
  String? createdAt;
  int? notificationGroupId;
  String? notificationGroupName;
  bool? isImmediate;
  String? scheduleDateTime;
  bool? isSent;
  String? sentAt;

  Notifications({
    this.memberNotificationId,
    this.memberId,
    this.communityNoticeId,
    this.notificationTypeId,
    this.notificationTypeName,
    this.notificationTypeColor,
    this.title,
    this.imagePaths,
    this.description,
    this.message,
    this.sendTime,
    this.pageSource,
    this.pageText,
    this.isRead,
    this.createdAt,
    this.notificationGroupId,
    this.notificationGroupName,
    this.isImmediate,
    this.scheduleDateTime,
    this.isSent,
    this.sentAt,
  });

  Notifications.fromJson(Map<String, dynamic> json) {
    memberNotificationId = json['memberNotificationId'];
    memberId = json['memberId'];
    communityNoticeId = json['communityNoticeId'];
    notificationTypeId = json['notificationTypeId'];
    notificationTypeName = json['notificationTypeName'];
    notificationTypeColor = json['notificationTypeColor'];
    title = json['title'];
    imagePaths =
        (json['imagePaths'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        <String>[];
    description = json['description'];
    message = json['message'];
    sendTime = json['sendTime'];
    pageSource = json['pageSource'];
    pageText = json['pageText'] ?? json['pageSourceText'];
    isRead = json['isRead'];
    createdAt = json['createdAt'];
    notificationGroupId = json['notificationGroupId'];
    notificationGroupName = json['notificationGroupName'];
    isImmediate = json['isImmediate'];
    scheduleDateTime = json['scheduleDateTime'];
    isSent = json['isSent'];
    sentAt = json['sentAt'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['memberNotificationId'] = this.memberNotificationId;
    data['memberId'] = this.memberId;
    data['communityNoticeId'] = this.communityNoticeId;
    data['notificationTypeId'] = this.notificationTypeId;
    data['notificationTypeName'] = this.notificationTypeName;
    data['notificationTypeColor'] = this.notificationTypeColor;
    data['title'] = this.title;
    data['imagePaths'] = this.imagePaths;
    data['description'] = this.description;
    data['message'] = this.message;
    data['sendTime'] = this.sendTime;
    data['pageSource'] = this.pageSource;
    data['pageText'] = this.pageText;
    data['isRead'] = this.isRead;
    data['createdAt'] = this.createdAt;
    data['notificationGroupId'] = this.notificationGroupId;
    data['notificationGroupName'] = this.notificationGroupName;
    data['isImmediate'] = this.isImmediate;
    data['scheduleDateTime'] = this.scheduleDateTime;
    data['isSent'] = this.isSent;
    data['sentAt'] = this.sentAt;
    return data;
  }

  int get id => communityNoticeId ?? memberNotificationId ?? 0;

  int get typeId => notificationTypeId ?? 0;

  String get typeName =>
      (notificationTypeName ?? '').trim().isNotEmpty
          ? notificationTypeName!.trim()
          : LK.notice_default_type.tr;

  Color get typeColor => type_model.parseNoticeColor(notificationTypeColor);

  String get safeTitle => title ?? '';

  String get safeDescription {
    final desc = (description ?? '').trim();
    if (desc.isNotEmpty) return description!;
    return message ?? '';
  }

  String get plainDescription {
    final raw = safeDescription;
    if (raw.isEmpty) return '';
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|li|h[1-6])>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  List<String> get safeImagePaths => imagePaths ?? const <String>[];

  dynamic get pageSourceText => pageText;

  String get groupName =>
      (notificationGroupName ?? '').trim().isNotEmpty
          ? notificationGroupName!.trim()
          : LK.notice_all_community_members.tr;

  DateTime? get scheduleDateTimeParsed =>
      scheduleDateTime != null ? DateTime.tryParse(scheduleDateTime!) : null;

  DateTime? get sentDateTime {
    final candidates = [sendTime, sentAt, createdAt];
    for (final c in candidates) {
      if (c != null && c.trim().isNotEmpty) {
        final parsed = DateTime.tryParse(c.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  DateTime get displayDate {
    final candidates = [sendTime, sentAt, scheduleDateTime, createdAt];
    for (final c in candidates) {
      if (c != null && c.trim().isNotEmpty) {
        final parsed = DateTime.tryParse(c.trim());
        if (parsed != null) return parsed;
      }
    }
    return DateTime.now();
  }

  bool get isScheduled {
    if (isSent == true) return false;
    if (isImmediate == true) return false;
    return scheduleDateTime != null && scheduleDateTime!.trim().isNotEmpty;
  }

  bool get isPublished => !isScheduled;
}

class Pagination {
  int? currentPage;
  int? pageSize;
  int? totalCount;
  int? totalPages;
  bool? hasPreviousPage;
  bool? hasNextPage;

  Pagination({
    this.currentPage,
    this.pageSize,
    this.totalCount,
    this.totalPages,
    this.hasPreviousPage,
    this.hasNextPage,
  });

  Pagination.fromJson(Map<String, dynamic> json) {
    currentPage = json['currentPage'];
    pageSize = json['pageSize'];
    totalCount = json['totalCount'];
    totalPages = json['totalPages'];
    hasPreviousPage = json['hasPreviousPage'];
    hasNextPage = json['hasNextPage'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['currentPage'] = this.currentPage;
    data['pageSize'] = this.pageSize;
    data['totalCount'] = this.totalCount;
    data['totalPages'] = this.totalPages;
    data['hasPreviousPage'] = this.hasPreviousPage;
    data['hasNextPage'] = this.hasNextPage;
    return data;
  }

  bool get canLoadMore =>
      hasNextPage == true ||
      ((currentPage ?? 1) < (totalPages ?? 1));
}
