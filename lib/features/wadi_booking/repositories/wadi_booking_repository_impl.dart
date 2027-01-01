import 'package:dio/dio.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:pscommunitymobileapp/core/constants/failures.dart';
import 'package:pscommunitymobileapp/core/localization/translation_keys.dart';
import 'package:pscommunitymobileapp/core/models/datewise_wadi_booking_demol.dart'
    as day_model;
import 'package:pscommunitymobileapp/core/models/monthly_wadibooking_calendar_model.dart'
    as monthly_model;
import 'package:pscommunitymobileapp/core/models/samaj_wadi_model.dart'
    as wadi_model;
import 'package:pscommunitymobileapp/core/models/wadi_booking_status_model.dart'
    as status_model;
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/network/network_exception_mapper.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/repositories/wadi_booking_repository.dart';

class WadiBookingRepositoryImpl implements WadiBookingRepository {
  WadiBookingRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Result<List<wadi_model.Data>>> getSamajWadiDropdown({
    int? samajId,
    bool isActive = true,
    CancelToken? cancelToken,
  }) async {
    final queryParameters = <String, dynamic>{
      if (samajId != null) 'samajId': samajId,
      'isActive': isActive,
    };

    try {
      final response = await _apiClient.get(
        ApiEndpoints.samajWadiDropdown,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final model = wadi_model.SamajWadiModel.fromJson(raw);
        if (model.succeeded != true) {
          return Error(ServerFailure(model.message ?? LK.notice_server_error.tr));
        }
        return Success(model.data ?? <wadi_model.Data>[]);
      }

      return const Success(<wadi_model.Data>[]);
    } catch (e, stack) {
      final failure = NetworkExceptionMapper.map(e);
      if (failure is! CancelFailure) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'WadiBookingRepositoryImpl.getSamajWadiDropdown failed',
        );
      }
      return Error(failure);
    }
  }

  @override
  Future<Result<List<monthly_model.Data>>> getMonthlyAvailability({
    int? wadiId,
    required int month,
    required int year,
    CancelToken? cancelToken,
  }) async {
    final queryParameters = <String, dynamic>{
      if (wadiId != null) 'wadiId': wadiId,
      'month': month,
      'year': year,
    };

    try {
      final response = await _apiClient.get(
        ApiEndpoints.WadiMonthlyAvailability,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final model = monthly_model.MonthlyWadiBookingCalendarModel.fromJson(
          raw,
        );
        if (model.succeeded != true) {
          return Error(ServerFailure(model.message ?? LK.notice_server_error.tr));
        }
        return Success(model.data ?? <monthly_model.Data>[]);
      }

      return const Success(<monthly_model.Data>[]);
    } catch (e, stack) {
      final failure = NetworkExceptionMapper.map(e);
      if (failure is! CancelFailure) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'WadiBookingRepositoryImpl.getMonthlyAvailability failed',
        );
      }
      return Error(failure);
    }
  }

  @override
  Future<Result<day_model.Data>> getDateWiseBookings({
    int? wadiId,
    required String bookingDate,
    CancelToken? cancelToken,
  }) async {
    final queryParameters = <String, dynamic>{
      if (wadiId != null) 'wadiId': wadiId,
      'bookingDate': bookingDate,
    };

    try {
      final response = await _apiClient.get(
        ApiEndpoints.wadiCalendar,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final model = day_model.DateWiseWadiBookingModel.fromJson(raw);
        if (model.succeeded != true) {
          return Error(ServerFailure(model.message ?? LK.notice_server_error.tr));
        }
        return Success(model.data ?? day_model.Data(bookings: []));
      }

      return Success(day_model.Data(bookings: []));
    } catch (e, stack) {
      final failure = NetworkExceptionMapper.map(e);
      if (failure is! CancelFailure) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'WadiBookingRepositoryImpl.getDateWiseBookings failed',
        );
      }
      return Error(failure);
    }
  }

  @override
  Future<Result<List<status_model.Data>>> getBookingStatusList({
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _apiClient.get(
        ApiEndpoints.wadiBookingStatusList,
        cancelToken: cancelToken,
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        final model = status_model.WadiBookingStatusModel.fromJson(raw);
        if (model.succeeded != true) {
          return Error(
            ServerFailure(model.message ?? LK.notice_server_error.tr),
          );
        }
        return Success(model.data ?? <status_model.Data>[]);
      }

      return const Success(<status_model.Data>[]);
    } catch (e, stack) {
      final failure = NetworkExceptionMapper.map(e);
      if (failure is! CancelFailure) {
        CrashReporter.recordError(
          e,
          stack,
          reason: 'WadiBookingRepositoryImpl.getBookingStatusList failed',
        );
      }
      return Error(failure);
    }
  }
}
