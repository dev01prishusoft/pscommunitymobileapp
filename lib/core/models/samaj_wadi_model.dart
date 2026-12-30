class SamajWadiModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;

  SamajWadiModel({this.statusCode, this.succeeded, this.message, this.data});

  SamajWadiModel.fromJson(Map<String, dynamic> json) {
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
  int? wadiId;
  int? samajId;
  String? wadiName;

  Data({this.wadiId, this.samajId, this.wadiName});

  Data.fromJson(Map<String, dynamic> json) {
    wadiId = json['wadiId'];
    samajId = json['samajId'];
    wadiName = json['wadiName'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['wadiId'] = this.wadiId;
    data['samajId'] = this.samajId;
    data['wadiName'] = this.wadiName;
    return data;
  }
}
