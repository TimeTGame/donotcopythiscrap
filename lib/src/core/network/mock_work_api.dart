import 'package:dio/dio.dart';

class MockWorkApi {
  static const _ticketPrefix = '/tickets/api/v1/user/';
  static const _meetingsPrefix = '/my/appointments/api/';
  static const _schema = 'sharix.tickets.participation.v1';
  final _comments = <Map<String, Object?>>[];
  int _ticketStatus = 131;
  Map<String, Object?> _verificationResult = const {};
  String _attendance = 'BOOKED';

  (int, Object?)? response(RequestOptions request) {
    final path = request.uri.path;
    if (path.startsWith(_ticketPrefix)) {
      return _ticket(request, path.substring(_ticketPrefix.length));
    }
    if (path == '${_meetingsPrefix}responsible/') {
      final now = DateTime.now();
      return (
        200,
        {
          'results': [
            {
              'public_id': '6a56db65-c6ce-4898-bc7f-83bec04ae68a',
              'title': 'Встреча по практике / Practice meeting',
              'status': 'OPEN',
              'start_at': now.add(const Duration(hours: 1)).toIso8601String(),
              'finish_at': now.add(const Duration(hours: 2)).toIso8601String(),
              'bookings': [
                {
                  'public_id': 'df939dfb-f6f3-4db4-b4e5-616ad5278b28',
                  'ticket_id': 701,
                  'status': _attendance,
                  'available_actions': {'attendance': _attendance == 'BOOKED'},
                },
              ],
            },
          ],
        },
      );
    }
    if (path ==
            '${_meetingsPrefix}bookings/df939dfb-f6f3-4db4-b4e5-616ad5278b28/attendance/' &&
        request.method == 'POST') {
      final action = (request.data as Map)['status'];
      if (_attendance != 'BOOKED' ||
          (action != 'ATTENDED' && action != 'NO_SHOW')) {
        return (409, {'detail': 'Attendance is unavailable'});
      }
      _attendance = action as String;
      return (200, {'status': _attendance});
    }
    return null;
  }

  (int, Object?) _ticket(RequestOptions request, String path) {
    Map<String, Object?> page(List<Map<String, Object?>> rows) => {
      'schema': _schema,
      'count': rows.length,
      'next_offset': null,
      'results': rows,
    };
    final ticket = <String, Object?>{
      'id': 701,
      'title': 'Проверить учебный документ / Review a sample document',
      'status': _ticketStatus,
      'available_statuses':
          _ticketStatus == 131
              ? [
                [141, 'DONE'],
                [149, 'WONTFIX'],
              ]
              : [],
      'verification': {
        'specialized': true,
        'contract': 'requirement-check-v1',
        'result': _verificationResult,
      },
    };
    if (path.isEmpty) return (200, page([ticket]));
    if (path == '701/') return (200, {'schema': _schema, 'ticket': ticket});
    if (path == '701/events/' ||
        path == '701/attachments/' && request.method == 'GET')
      return (200, page([]));
    if (path == '701/comments/') {
      if (request.method == 'GET')
        return (200, page(_comments.reversed.toList()));
      _comments.add({
        'id': _comments.length + 1,
        'author_id': 1,
        'body': (request.data as Map)['body'],
        'created_at': DateTime.now().toIso8601String(),
      });
      return (201, {'schema': _schema, 'comment_id': _comments.length});
    }
    if (path == '701/status/' && request.method == 'POST') {
      final target = (request.data as Map)['status'];
      if (_ticketStatus != 131 || target != 141 && target != 149)
        return (409, {'detail': 'Transition is unavailable'});
      _ticketStatus = target as int;
      final data = request.data as Map;
      _verificationResult = {
        'comment': data['verification-comment'],
        'score_value': data['verification-score-value'],
        'score_max': data['verification-score-max'],
        'score_percent': data['verification-score-percent'],
      };
      (ticket['verification'] as Map)['result'] = _verificationResult;
      ticket['status'] = _ticketStatus;
      ticket['available_statuses'] = [];
      return (200, {'schema': _schema, 'ticket': ticket});
    }
    return (404, {'detail': 'Ticket operation unavailable in demo'});
  }
}
