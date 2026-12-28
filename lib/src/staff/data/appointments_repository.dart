import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/providers/base_providers.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/staff/models/appointment.dart';

final appointmentsRepositoryProvider =
    Provider.autoDispose<AppointmentsRepository>((ref) {
      ref.watch(sessionControllerProvider);
      return AppointmentsRepository(ref.watch(apiClientProvider));
    });

final staffAppointmentsProvider =
    FutureProvider.autoDispose<List<StaffAppointment>>(
      (ref) => ref.watch(appointmentsRepositoryProvider).responsible(),
    );

class AppointmentsRepository {
  AppointmentsRepository(this._api);
  final ApiClient _api;

  String _url(String suffix) => '${_api.baseUrl}/my/appointments/api/$suffix';

  Future<List<StaffAppointment>> responsible() async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _url('responsible/'),
        query: {'all': '1'},
      ),
    );
    if (response['results'] is! List)
      throw const FormatException('Invalid appointment API response');
    return jsonList(
      response['results'],
    ).map((row) => StaffAppointment.fromJson(jsonMap(row))).toList();
  }

  Future<void> markAttendance(
    AppointmentBooking booking,
    Attendance attendance,
  ) async {
    if (!booking.canMarkAttendance ||
        !RegExp(r'^[0-9a-f-]{36}$').hasMatch(booking.publicId)) {
      throw ArgumentError('Attendance action is unavailable');
    }
    await _api.request<Object?>(
      'POST',
      _url('bookings/${booking.publicId}/attendance/'),
      data: {'status': attendance.code},
    );
  }
}
