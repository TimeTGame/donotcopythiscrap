import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.data});

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    final data = response?.data;
    String message = error.message ?? 'Ошибка сети';
    if (data is Map) {
      final detail = data['detail'] ?? data['message'] ?? data['error'];
      final validation = _formatApiErrors(
        data['errors'] ?? data['non_field_errors'],
      );
      if (detail != null && detail.toString().trim().isNotEmpty) {
        message = detail.toString();
      } else if (validation.isNotEmpty) {
        message = validation;
      }
    } else if (data is String && data.isNotEmpty) {
      if (_looksLikeHtml(data)) {
        final statusCode = response?.statusCode;
        message = statusCode == null ? 'HTTP error' : 'HTTP $statusCode';
      } else {
        message = data;
      }
    }
    return ApiException(message, statusCode: response?.statusCode, data: data);
  }

  final String message;
  final int? statusCode;
  final Object? data;

  @override
  String toString() => message;
}

String _formatApiErrors(Object? value) {
  if (value == null) return '';
  if (value is List) {
    return value
        .map(_formatApiErrors)
        .where((item) => item.isNotEmpty)
        .join('\n');
  }
  if (value is Map) {
    return value.entries
        .map((entry) {
          final message = _formatApiErrors(entry.value);
          if (message.isEmpty) return '';
          return '${entry.key}: $message';
        })
        .where((item) => item.isNotEmpty)
        .join('\n');
  }
  return value.toString().trim();
}

bool _looksLikeHtml(String value) {
  final normalized = value.trimLeft().toLowerCase();
  return normalized.startsWith('<!doctype html') ||
      normalized.startsWith('<html') ||
      normalized.contains('<body') ||
      normalized.contains('<title>');
}
