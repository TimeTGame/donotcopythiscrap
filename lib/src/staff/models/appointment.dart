import 'package:sharix_mobile/src/core/utils/json.dart';

class StaffAppointment {
  StaffAppointment.fromJson(Map<String, dynamic> json)
    : publicId = jsonString(json['public_id']),
      title = jsonString(json['title']),
      status = jsonString(json['status']),
      start = jsonDate(json['start_at']),
      finish = jsonDate(json['finish_at']),
      place = jsonString(json['place']),
      connection = Uri.tryParse(jsonString(json['connection_url'])),
      instructions = jsonString(json['instructions']),
      bookings =
          jsonList(
            json['bookings'],
          ).map((item) => AppointmentBooking.fromJson(jsonMap(item))).toList();

  final String publicId;
  final String title;
  final String status;
  final DateTime? start;
  final DateTime? finish;
  final String place;
  final Uri? connection;
  final String instructions;
  final List<AppointmentBooking> bookings;
}

class AppointmentBooking {
  AppointmentBooking.fromJson(Map<String, dynamic> json)
    : publicId = jsonString(json['public_id']),
      ticketId = jsonInt(json['ticket_id']),
      status = jsonString(json['status']),
      canMarkAttendance =
          jsonMap(json['available_actions'])['attendance'] == true;

  final String publicId;
  final int ticketId;
  final String status;
  final bool canMarkAttendance;
}

enum Attendance {
  attended('ATTENDED'),
  noShow('NO_SHOW');

  const Attendance(this.code);
  final String code;
}
