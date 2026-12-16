import 'dart:ui';

class NotificationTypeModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  List<Data>? data;

  NotificationTypeModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  NotificationTypeModel.fromJson(Map<String, dynamic> json) {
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
  String? name;
  String? color;

  Data({this.id, this.name, this.color});

  Data.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    color = json['color'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['color'] = this.color;
    return data;
  }
}

Color parseNoticeColor(
  String? hex, {
  Color fallback = const Color(0xFF1E3A8A),
}) {
  final raw = (hex ?? '').trim().replaceFirst('#', '');
  if (raw.length == 6) {
    final parsed = int.tryParse('FF$raw', radix: 16);
    if (parsed != null) return Color(parsed);
  } else if (raw.length == 8) {
    final parsed = int.tryParse(raw, radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return fallback;
}