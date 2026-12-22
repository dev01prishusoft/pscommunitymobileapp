class HeadMemberAddresModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;
  Pagination? pagination;

  HeadMemberAddresModel(
      {this.statusCode,
      this.succeeded,
      this.message,
      this.data,
      this.pagination});

  HeadMemberAddresModel.fromJson(Map<String, dynamic> json) {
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
  int? memberAddressId;
  int? memberId;
  int? addressTypeId;
  String? addressTypeName;
  int? stateId;
  String? stateName;
  int? districtId;
  String? districtName;
  int? talukaId;
  String? talukaName;
  int? areaId;
  String? areaName;
  String? addressLine1;
  String? addressLine2;
  String? landmark;
  String? pincode;
  String? searchText;
  bool? isPrimary;
  bool? isActive;
  String? createdAt;
  int? createdBy;
  String? updatedAt;
  int? updatedBy;

  Data(
      {this.memberAddressId,
      this.memberId,
      this.addressTypeId,
      this.addressTypeName,
      this.stateId,
      this.stateName,
      this.districtId,
      this.districtName,
      this.talukaId,
      this.talukaName,
      this.areaId,
      this.areaName,
      this.addressLine1,
      this.addressLine2,
      this.landmark,
      this.pincode,
      this.searchText,
      this.isPrimary,
      this.isActive,
      this.createdAt,
      this.createdBy,
      this.updatedAt,
      this.updatedBy});

  Data.fromJson(Map<String, dynamic> json) {
    memberAddressId = json['memberAddressId'];
    memberId = json['memberId'];
    addressTypeId = json['addressTypeId'];
    addressTypeName = json['addressTypeName'];
    stateId = json['stateId'];
    stateName = json['stateName'];
    districtId = json['districtId'];
    districtName = json['districtName'];
    talukaId = json['talukaId'];
    talukaName = json['talukaName'];
    areaId = json['areaId'];
    areaName = json['areaName'];
    addressLine1 = json['addressLine1'];
    addressLine2 = json['addressLine2'];
    landmark = json['landmark'];
    pincode = json['pincode'];
    searchText = json['searchText'];
    isPrimary = json['isPrimary'];
    isActive = json['isActive'];
    createdAt = json['createdAt'];
    createdBy = json['createdBy'];
    updatedAt = json['updatedAt'];
    updatedBy = json['updatedBy'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['memberAddressId'] = this.memberAddressId;
    data['memberId'] = this.memberId;
    data['addressTypeId'] = this.addressTypeId;
    data['addressTypeName'] = this.addressTypeName;
    data['stateId'] = this.stateId;
    data['stateName'] = this.stateName;
    data['districtId'] = this.districtId;
    data['districtName'] = this.districtName;
    data['talukaId'] = this.talukaId;
    data['talukaName'] = this.talukaName;
    data['areaId'] = this.areaId;
    data['areaName'] = this.areaName;
    data['addressLine1'] = this.addressLine1;
    data['addressLine2'] = this.addressLine2;
    data['landmark'] = this.landmark;
    data['pincode'] = this.pincode;
    data['searchText'] = this.searchText;
    data['isPrimary'] = this.isPrimary;
    data['isActive'] = this.isActive;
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
