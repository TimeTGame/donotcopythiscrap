import 'package:sharix_mobile/src/core/utils/json.dart';

enum TicketScope {
  mine('mine'),
  created('created'),
  accessible('read');

  const TicketScope(this.code);
  final String code;
}

class TicketPage<T> {
  const TicketPage(this.items, this.nextOffset);
  final List<T> items;
  final int? nextOffset;
}

class TicketStatusOption {
  const TicketStatusOption(this.code, this.label);
  final int code;
  final String label;
}

class Ticket {
  Ticket.fromJson(Map<String, dynamic> json)
    : id = jsonInt(json['id']),
      title = jsonString(json['title']),
      note = jsonString(json['note']),
      status = jsonInt(json['status']),
      statusLabel = jsonString(json['status_label']),
      updatedAt = jsonDate(json['updated_at']),
      dueDate = jsonDate(json['due_date']),
      verification = TicketVerification.fromJson(jsonMap(json['verification'])),
      availableStatuses = [
        if (json['management_via_order'] != true)
          for (final item in jsonList(json['available_statuses']))
            if (item is List && item.length == 2 && jsonInt(item[0]) > 0)
              TicketStatusOption(jsonInt(item[0]), jsonString(item[1])),
      ];

  final int id;
  final String title;
  final String note;
  final int status;
  final String statusLabel;
  final DateTime? updatedAt;
  final DateTime? dueDate;
  final TicketVerification verification;
  final List<TicketStatusOption> availableStatuses;
}

class TicketVerification {
  TicketVerification.fromJson(Map<String, dynamic> json)
    : specialized = jsonBool(json['specialized']),
      contract = jsonString(json['contract']),
      level = jsonString(json['requested_check_level']),
      result = jsonMap(json['result']);

  final bool specialized;
  final String contract;
  final String level;
  final Map<String, dynamic> result;

  bool get acceptsScore => contract == 'requirement-check-v1';
  bool takesResult(int targetStatus) =>
      specialized && (targetStatus == 141 || targetStatus == 149);
}

class TicketMessage {
  TicketMessage.fromJson(Map<String, dynamic> json)
    : body = jsonString(json['body']),
      authorId = jsonInt(json['author_id']),
      createdAt = jsonDate(json['created_at']);

  final String body;
  final int authorId;
  final DateTime? createdAt;
}

class TicketAttachment {
  TicketAttachment.fromJson(Map<String, dynamic> json)
    : id = jsonInt(json['id']),
      name = jsonString(json['filename']),
      size = jsonInt(json['size']),
      canRemove = jsonBool(json['can_remove']);

  final int id;
  final String name;
  final int size;
  final bool canRemove;

  bool get isImage =>
      RegExp(r'\.(png|jpe?g|gif)$', caseSensitive: false).hasMatch(name);
}
