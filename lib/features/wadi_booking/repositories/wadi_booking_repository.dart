import 'package:dio/dio.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/models/datewise_wadi_booking_demol.dart'
    as day_model;
import 'package:pscommunitymobileapp/core/models/monthly_wadibooking_calendar_model.dart'
    as monthly_model;
import 'package:pscommunitymobileapp/core/models/samaj_wadi_model.dart'
    as wadi_model;
import 'package:pscommunitymobileapp/core/models/wadi_booking_status_model.dart'
    as status_model;

abstract class WadiBookingRepository {
  Future<Result<List<wadi_model.Data>>> getSamajWadiDropdown({
    int? samajId,
    bool isActive = true,
    CancelToken? cancelToken,
  });

  Future<Result<List<monthly_model.Data>>> getMonthlyAvailability({
    int? wadiId,
    required int month,
    required int year,
    CancelToken? cancelToken,
  });

  Future<Result<day_model.Data>> getDateWiseBookings({
    int? wadiId,
    required String bookingDate,
    CancelToken? cancelToken,
  });

  Future<Result<List<status_model.Data>>> getBookingStatusList({
    CancelToken? cancelToken,
  });
}
