class WadiBookingStatusModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;

  WadiBookingStatusModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  WadiBookingStatusModel.fromJson(Map<String, dynamic> json) {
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
  int? id;
  String? code;
  String? name;
  String? nameEnglish;
  String? colorCode;

  Data({this.id, this.code, this.name, this.nameEnglish, this.colorCode});

  Data.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    code = json['code'];
    name = json['name'];
    nameEnglish = json['nameEnglish'];
    colorCode = json['colorCode'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['code'] = this.code;
    data['name'] = this.name;
    data['nameEnglish'] = this.nameEnglish;
    data['colorCode'] = this.colorCode;
    return data;
  }
}
