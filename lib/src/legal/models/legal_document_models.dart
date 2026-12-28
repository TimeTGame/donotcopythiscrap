import 'package:sharix_mobile/src/core/utils/json.dart';

class LegalDocumentSummary {
  const LegalDocumentSummary({
    required this.code,
    required this.title,
    required this.kind,
    required this.description,
    required this.available,
    required this.unavailableReason,
  });

  factory LegalDocumentSummary.fromJson(Map<String, dynamic> json) =>
      LegalDocumentSummary(
        code: jsonString(json['code']),
        title: jsonString(json['title']),
        kind: jsonString(json['kind']),
        description: jsonString(json['description']),
        available: jsonBool(json['available'], true),
        unavailableReason: jsonString(json['unavailable_reason']),
      );

  final String code;
  final String title;
  final String kind;
  final String description;
  final bool available;
  final String unavailableReason;
}

class LegalDocumentCollection {
  const LegalDocumentCollection({
    required this.enabled,
    required this.scope,
    required this.objectId,
    required this.reason,
    required this.documents,
  });

  factory LegalDocumentCollection.fromJson(Map<String, dynamic> json) =>
      LegalDocumentCollection(
        enabled: jsonBool(json['enabled']),
        scope: jsonString(json['scope']),
        objectId: jsonInt(json['object_id'] ?? json['order_id']),
        reason: jsonString(json['reason']),
        documents: jsonList(json['documents'])
            .map((item) => LegalDocumentSummary.fromJson(jsonMap(item)))
            .where((item) => item.code.isNotEmpty)
            .toList(growable: false),
      );

  final bool enabled;
  final String scope;
  final int objectId;
  final String reason;
  final List<LegalDocumentSummary> documents;
}

class LegalDocument extends LegalDocumentSummary {
  const LegalDocument({
    required super.code,
    required super.title,
    required super.kind,
    required super.description,
    required super.available,
    required super.unavailableReason,
    required this.filename,
    required this.contentFormat,
    required this.content,
    required this.isDraft,
    required this.warnings,
    required this.errors,
  });

  factory LegalDocument.fromJson(Map<String, dynamic> json) => LegalDocument(
    code: jsonString(json['code']),
    title: jsonString(json['title']),
    kind: jsonString(json['kind']),
    description: jsonString(json['description']),
    available: jsonBool(json['available'], true),
    unavailableReason: jsonString(json['unavailable_reason']),
    filename: jsonString(json['filename']),
    contentFormat: jsonString(json['content_format']),
    content: jsonString(json['content']),
    isDraft: jsonBool(json['is_draft']),
    warnings: jsonList(
      json['warnings'],
    ).map(jsonString).where((item) => item.isNotEmpty).toList(growable: false),
    errors: jsonList(
      json['errors'],
    ).map(jsonString).where((item) => item.isNotEmpty).toList(growable: false),
  );

  final String filename;
  final String contentFormat;
  final String content;
  final bool isDraft;
  final List<String> warnings;
  final List<String> errors;
}

class LegalDocumentResult {
  const LegalDocumentResult({
    required this.enabled,
    required this.reason,
    required this.document,
  });

  factory LegalDocumentResult.fromJson(Map<String, dynamic> json) {
    final document = jsonMap(json['document']);
    return LegalDocumentResult(
      enabled: jsonBool(json['enabled']),
      reason: jsonString(json['reason']),
      document: document.isEmpty ? null : LegalDocument.fromJson(document),
    );
  }

  final bool enabled;
  final String reason;
  final LegalDocument? document;
}

class LegalDocumentCollectionKey {
  const LegalDocumentCollectionKey(this.apiPath);

  final String apiPath;

  @override
  bool operator ==(Object other) =>
      other is LegalDocumentCollectionKey && other.apiPath == apiPath;

  @override
  int get hashCode => apiPath.hashCode;
}

class LegalDocumentKey {
  const LegalDocumentKey(this.apiPath, this.code);

  final String apiPath;
  final String code;

  @override
  bool operator ==(Object other) =>
      other is LegalDocumentKey &&
      other.apiPath == apiPath &&
      other.code == code;

  @override
  int get hashCode => Object.hash(apiPath, code);
}
