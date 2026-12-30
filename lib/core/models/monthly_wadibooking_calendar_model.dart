class MonthlyWadiBookingCalendarModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;

  MonthlyWadiBookingCalendarModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  MonthlyWadiBookingCalendarModel.fromJson(Map<String, dynamic> json) {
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
  String? date;
  List<CalendarData>? data;

  Data({this.date, this.data});

  Data.fromJson(Map<String, dynamic> json) {
    date = json['date'];
    if (json['data'] != null) {
      data = <CalendarData>[];
      json['data'].forEach((v) {
        data!.add(new CalendarData.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['date'] = this.date;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class CalendarData {
  int? wadiId;
  String? wadiName;
  bool? fullyBooked;
  bool? partiallyBooked;
  String? status;

  CalendarData(
      {this.wadiId,
      this.wadiName,
      this.fullyBooked,
      this.partiallyBooked,
      this.status});

  CalendarData.fromJson(Map<String, dynamic> json) {
    wadiId = json['wadiId'];
    wadiName = json['wadiName'];
    fullyBooked = json['fullyBooked'];
    partiallyBooked = json['partiallyBooked'];
    status = json['status'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['wadiId'] = this.wadiId;
    data['wadiName'] = this.wadiName;
    data['fullyBooked'] = this.fullyBooked;
    data['partiallyBooked'] = this.partiallyBooked;
    data['status'] = this.status;
    return data;
  }
}
