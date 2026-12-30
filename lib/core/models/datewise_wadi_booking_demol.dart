class DateWiseWadiBookingModel {
  int? statusCode;
  bool? succeeded;
  String? message;
  Data? data;

  DateWiseWadiBookingModel(
      {this.statusCode, this.succeeded, this.message, this.data});

  DateWiseWadiBookingModel.fromJson(Map<String, dynamic> json) {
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
  int? totalBookings;
  int? confirmedCount;
  int? pendingCount;
  List<Bookings>? bookings;

  Data(
      {this.totalBookings,
      this.confirmedCount,
      this.pendingCount,
      this.bookings});

  Data.fromJson(Map<String, dynamic> json) {
    totalBookings = json['totalBookings'];
    confirmedCount = json['confirmedCount'];
    pendingCount = json['pendingCount'];
    if (json['bookings'] != null) {
      bookings = <Bookings>[];
      json['bookings'].forEach((v) {
        bookings!.add(new Bookings.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['totalBookings'] = this.totalBookings;
    data['confirmedCount'] = this.confirmedCount;
    data['pendingCount'] = this.pendingCount;
    if (this.bookings != null) {
      data['bookings'] = this.bookings!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class Bookings {
  int? bookingId;
  int? wadiId;
  String? wadiName;
  String? occasion;
  int? bookedByMemberId;
  String? bookedBy;
  String? contactNumber;
  String? bookingDate;
  String? startTime;
  String? endTime;
  String? timeSlot;
  int? guestCount;
  String? status;
  String? notes;

  Bookings(
      {this.bookingId,
      this.wadiId,
      this.wadiName,
      this.occasion,
      this.bookedByMemberId,
      this.bookedBy,
      this.contactNumber,
      this.bookingDate,
      this.startTime,
      this.endTime,
      this.timeSlot,
      this.guestCount,
      this.status,
      this.notes});

  Bookings.fromJson(Map<String, dynamic> json) {
    bookingId = json['bookingId'];
    wadiId = json['wadiId'];
    wadiName = json['wadiName'];
    occasion = json['occasion'];
    bookedByMemberId = json['bookedByMemberId'];
    bookedBy = json['bookedBy'];
    contactNumber = json['contactNumber'];
    bookingDate = json['bookingDate'];
    startTime = json['startTime'];
    endTime = json['endTime'];
    timeSlot = json['timeSlot'];
    guestCount = json['guestCount'];
    status = json['status'];
    notes = json['notes'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['bookingId'] = this.bookingId;
    data['wadiId'] = this.wadiId;
    data['wadiName'] = this.wadiName;
    data['occasion'] = this.occasion;
    data['bookedByMemberId'] = this.bookedByMemberId;
    data['bookedBy'] = this.bookedBy;
    data['contactNumber'] = this.contactNumber;
    data['bookingDate'] = this.bookingDate;
    data['startTime'] = this.startTime;
    data['endTime'] = this.endTime;
    data['timeSlot'] = this.timeSlot;
    data['guestCount'] = this.guestCount;
    data['status'] = this.status;
    data['notes'] = this.notes;
    return data;
  }
}
