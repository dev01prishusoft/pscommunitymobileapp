class NotificationPageSourceModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;

  NotificationPageSourceModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  NotificationPageSourceModel.fromJson(Map<String, dynamic> json) {
    statusCode = json['statusCode'];
    succeeded = json['succeeded'];
    message = json['message'];
    if (json['data'] != null) {
      data = <Data>[];
      json['data'].forEach((v) {
        data!.add(new Data.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['statusCode'] = this.statusCode;
    data['succeeded'] = this.succeeded;
    data['message'] = this.message;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Data {
  String? pageValue;
  String? pageText;

  Data({this.pageValue, this.pageText});

  Data.fromJson(Map<String, dynamic> json) {
    pageValue = json['pageValue'];
    pageText = json['pageText'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['pageValue'] = this.pageValue;
    data['pageText'] = this.pageText;
    return data;
  }
}
