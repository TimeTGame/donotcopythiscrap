import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/providers/base_providers.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/tickets/models/ticket_models.dart';

final ticketsRepositoryProvider = Provider.autoDispose<TicketsRepository>((
  ref,
) {
  ref.watch(sessionControllerProvider);
  return TicketsRepository(ref.watch(apiClientProvider));
});

class TicketsRepository {
  TicketsRepository(this._api);

  final ApiClient _api;
  static const root = '/tickets/api/v1/user/';
  static const schema = 'sharix.tickets.participation.v1';
  static const maxUploadSize = 5000000;

  Future<TicketPage<Ticket>> list(TicketScope scope, int offset) =>
      _page('', offset, Ticket.fromJson, query: {'scope': scope.code});

  Future<Ticket> detail(int id) async =>
      Ticket.fromJson(jsonMap((await _request('GET', '$id/'))['ticket']));

  Future<TicketPage<TicketMessage>> discussion(
    int id,
    int offset, {
    required bool events,
  }) => _page(
    '$id/${events ? 'events' : 'comments'}/',
    offset,
    TicketMessage.fromJson,
  );

  Future<TicketPage<TicketAttachment>> attachments(int id, int offset) =>
      _page('$id/attachments/', offset, TicketAttachment.fromJson);

  Future<void> comment(int id, String body) async {
    await _request('POST', '$id/comments/', data: {'body': body});
  }

  Future<void> transition(
    int id,
    TicketStatusOption status,
    Map<String, String> result,
  ) async {
    await _request(
      'POST',
      '$id/status/',
      data: {'status': status.code, ...result},
    );
  }

  Future<void> attach(int id, String name, List<int> bytes) async {
    await _request(
      'POST',
      '$id/attachments/',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: name),
      }),
    );
  }

  Future<void> remove(int id, int attachment) async {
    await _request('DELETE', '$id/attachments/$attachment/');
  }

  Future<List<int>> attachmentBytes(int id, int attachment) =>
      _api.requestBytes(
        'GET',
        '${_api.baseUrl}$root$id/attachments/$attachment/download/',
      );

  Future<TicketPage<T>> _page<T>(
    String path,
    int offset,
    T Function(Map<String, dynamic>) parse, {
    Map<String, dynamic> query = const {},
  }) async {
    final payload = await _request(
      'GET',
      path,
      query: {...query, 'limit': 50, 'offset': offset},
    );
    final next = jsonInt(payload['next_offset'], -1);
    return TicketPage(
      jsonList(payload['results']).map((item) => parse(jsonMap(item))).toList(),
      next > offset ? next : null,
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    final result = jsonMap(
      await _api.request<Object?>(
        method,
        '${_api.baseUrl}$root$path',
        data: data,
        query: query,
      ),
    );
    if (result['schema'] != schema)
      throw const FormatException('Invalid ticket API response');
    return result;
  }
}
