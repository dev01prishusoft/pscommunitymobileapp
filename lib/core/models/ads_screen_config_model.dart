class AdsScreenConfigModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  Data? data;

  AdsScreenConfigModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  AdsScreenConfigModel.fromJson(Map<String, dynamic> json) {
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
  bool? isGloballyEnabled;
  int? defaultInListInterval;
  List<Screens>? screens;

  Data({this.isGloballyEnabled, this.defaultInListInterval, this.screens});

  Data.fromJson(Map<String, dynamic> json) {
    isGloballyEnabled = json['isGloballyEnabled'];
    defaultInListInterval = json['defaultInListInterval'];
    if (json['screens'] != null) {
      screens = <Screens>[];
      json['screens'].forEach((v) {
        screens!.add(new Screens.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['isGloballyEnabled'] = this.isGloballyEnabled;
    data['defaultInListInterval'] = this.defaultInListInterval;
    if (this.screens != null) {
      data['screens'] = this.screens!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Screens {
  String? route;
  String? screenName;
  TopBanner? topBanner;
  TopBanner? bottomBanner;
  InList? inList;

  Screens(
      {this.route,
      this.screenName,
      this.topBanner,
      this.bottomBanner,
      this.inList});

  Screens.fromJson(Map<String, dynamic> json) {
    route = json['route'];
    screenName = json['screenName'];
    topBanner = json['topBanner'] != null
        ? new TopBanner.fromJson(json['topBanner'])
        : null;
    bottomBanner = json['bottomBanner'] != null
        ? new TopBanner.fromJson(json['bottomBanner'])
        : null;
    inList =
        json['inList'] != null ? new InList.fromJson(json['inList']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['route'] = this.route;
    data['screenName'] = this.screenName;
    if (this.topBanner != null) {
      data['topBanner'] = this.topBanner!.toJson();
    }
    if (this.bottomBanner != null) {
      data['bottomBanner'] = this.bottomBanner!.toJson();
    }
    if (this.inList != null) {
      data['inList'] = this.inList!.toJson();
    }
    return data;
  }
}

class TopBanner {
  bool? enabled;
  String? placementCode;

  TopBanner({this.enabled, this.placementCode});

  TopBanner.fromJson(Map<String, dynamic> json) {
    enabled = json['enabled'];
    placementCode = json['placementCode'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['enabled'] = this.enabled;
    data['placementCode'] = this.placementCode;
    return data;
  }
}

class InList {
  bool? enabled;
  int? interval;
  String? placementCode;

  InList({this.enabled, this.interval, this.placementCode});

  InList.fromJson(Map<String, dynamic> json) {
    enabled = json['enabled'];
    interval = json['interval'];
    placementCode = json['placementCode'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['enabled'] = this.enabled;
    data['interval'] = this.interval;
    data['placementCode'] = this.placementCode;
    return data;
  }
}
