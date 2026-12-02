class TabManagementModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  Data? data;

  TabManagementModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  TabManagementModel.fromJson(Map<String, dynamic> json) {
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
  List<Tabs>? tabs;

  Data({this.tabs});

  Data.fromJson(Map<String, dynamic> json) {
    if (json['tabs'] != null) {
      tabs = <Tabs>[];
      json['tabs'].forEach((v) {
        tabs!.add(new Tabs.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    if (this.tabs != null) {
      data['tabs'] = this.tabs!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Tabs {
  String? key;
  bool? isVisible;
  int? sortOrder;

  Tabs({this.key, this.isVisible, this.sortOrder});

  Tabs.fromJson(Map<String, dynamic> json) {
    key = json['key'];
    isVisible = json['isVisible'];
    sortOrder = json['sortOrder'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['key'] = this.key;
    data['isVisible'] = this.isVisible;
    data['sortOrder'] = this.sortOrder;
    return data;
  }
}
