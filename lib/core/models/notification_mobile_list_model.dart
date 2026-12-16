import 'package:flutter/material.dart';
import 'package:pscommunitymobileapp/core/models/notification_type_model.dart'
    show parseNoticeColor;

class NotificationMobileListModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;
  Pagination? pagination;

  NotificationMobileListModel(
      {this.statusCode,
      this.succeeded,
      this.message,
      this.data,
      this.pagination});

  NotificationMobileListModel.fromJson(Map<String, dynamic> json) {
    statusCode = json['statusCode'];
    succeeded = json['succeeded'];
    message = json['message'];
    if (json['data'] != null) {
      data = <Data>[];
      json['data'].forEach((v) {
        data!.add(new Data.fromJson(v));
      });
    }
    pagination = json['pagination'] != null
        ? new Pagination.fromJson(json['pagination'])
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['statusCode'] = this.statusCode;
    data['succeeded'] = this.succeeded;
    data['message'] = this.message;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    if (this.pagination != null) {
      data['pagination'] = this.pagination!.toJson();
    }
    return data;
  }
}

class Data {
  int? communityNoticeId;
  int? samajId;
  int? notificationTypeId;
  String? notificationTypeName;
  String? notificationTypeColor;
  dynamic pageSource;
  dynamic pageSourceText;
  int? notificationGroupId;
  String? notificationGroupName;
  bool? isImmediate;
  String? scheduleDateTime;
  String? title;
  List<String>? imagePaths;
  String? description;
  bool? isSent;
  String? sentAt;
  String? createdAt;
  int? createdBy;
  String? updatedAt;
  int? updatedBy;

  Data(
      {this.communityNoticeId,
      this.samajId,
      this.notificationTypeId,
      this.notificationTypeName,
      this.notificationTypeColor,
      this.pageSource,
      this.pageSourceText,
      this.notificationGroupId,
      this.notificationGroupName,
      this.isImmediate,
      this.scheduleDateTime,
      this.title,
      this.imagePaths,
      this.description,
      this.isSent,
      this.sentAt,
      this.createdAt,
      this.createdBy,
      this.updatedAt,
      this.updatedBy});

  Data.fromJson(Map<String, dynamic> json) {
    communityNoticeId = json['communityNoticeId'];
    samajId = json['samajId'];
    notificationTypeId = json['notificationTypeId'];
    notificationTypeName = json['notificationTypeName'];
    notificationTypeColor = json['notificationTypeColor'];
    pageSource = json['pageSource'];
    pageSourceText = json['pageSourceText'];
    notificationGroupId = json['notificationGroupId'];
    notificationGroupName = json['notificationGroupName'];
    isImmediate = json['isImmediate'];
    scheduleDateTime = json['scheduleDateTime'];
    title = json['title'];
    imagePaths = (json['imagePaths'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        <String>[];
    description = json['description'];
    isSent = json['isSent'];
    sentAt = json['sentAt'];
    createdAt = json['createdAt'];
    createdBy = json['createdBy'];
    updatedAt = json['updatedAt'];
    updatedBy = json['updatedBy'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['communityNoticeId'] = this.communityNoticeId;
    data['samajId'] = this.samajId;
    data['notificationTypeId'] = this.notificationTypeId;
    data['notificationTypeName'] = this.notificationTypeName;
    data['notificationTypeColor'] = this.notificationTypeColor;
    data['pageSource'] = this.pageSource;
    data['pageSourceText'] = this.pageSourceText;
    data['notificationGroupId'] = this.notificationGroupId;
    data['notificationGroupName'] = this.notificationGroupName;
    data['isImmediate'] = this.isImmediate;
    data['scheduleDateTime'] = this.scheduleDateTime;
    data['title'] = this.title;
    data['imagePaths'] = this.imagePaths;
    data['description'] = this.description;
    data['isSent'] = this.isSent;
    data['sentAt'] = this.sentAt;
    data['createdAt'] = this.createdAt;
    data['createdBy'] = this.createdBy;
    data['updatedAt'] = this.updatedAt;
    data['updatedBy'] = this.updatedBy;
    return data;
  }
}

class Pagination {
  int? currentPage;
  int? pageSize;
  int? totalCount;
  int? totalPages;
  bool? hasPreviousPage;
  bool? hasNextPage;

  Pagination(
      {this.currentPage,
      this.pageSize,
      this.totalCount,
      this.totalPages,
      this.hasPreviousPage,
      this.hasNextPage});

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
}

extension NotificationNoticeItemX on Data {
  int get id => communityNoticeId ?? 0;
  int get typeId => notificationTypeId ?? 0;
  String get typeName => notificationTypeName ?? '';
  String get groupName => notificationGroupName ?? 'All Community Members';
  String get safeTitle => title ?? '';
  String get safeDescription => description ?? '';
  List<String> get safeImagePaths => imagePaths ?? const [];

  bool get isPublished => (isSent ?? false) || (isImmediate ?? false);
  bool get isScheduled => !isPublished;

  DateTime? get sentDateTime =>
      sentAt != null ? DateTime.tryParse(sentAt!)?.toLocal() : null;
  DateTime? get createdDateTime =>
      createdAt != null ? DateTime.tryParse(createdAt!)?.toLocal() : null;
  DateTime? get updatedDateTime =>
      updatedAt != null ? DateTime.tryParse(updatedAt!)?.toLocal() : null;
  DateTime? get scheduleDateTimeParsed {
    final raw = scheduleDateTime?.trim();
    if (raw == null || raw.isEmpty) return null;
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso.toLocal();
    final match = RegExp(
      r'^(\d{2})-(\d{2})-(\d{4})\s+(\d{2}):(\d{2}):(\d{2})$',
    ).firstMatch(raw);
    if (match != null) {
      return DateTime(
        int.parse(match.group(3)!),
        int.parse(match.group(2)!),
        int.parse(match.group(1)!),
        int.parse(match.group(4)!),
        int.parse(match.group(5)!),
        int.parse(match.group(6)!),
      );
    }
    return null;
  }

  DateTime get displayDate =>
      sentDateTime ??
      createdDateTime ??
      updatedDateTime ??
      scheduleDateTimeParsed ??
      DateTime.now();

  Color get typeColor => parseNoticeColor(notificationTypeColor);

  String get plainDescription => safeDescription
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

extension NotificationPaginationX on Pagination {
  bool get canLoadMore =>
      (hasNextPage ?? false) || ((currentPage ?? 1) < (totalPages ?? 1));
}
