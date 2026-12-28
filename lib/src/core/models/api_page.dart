import 'package:sharix_mobile/src/core/utils/json.dart';

class ApiPage<T> {
  const ApiPage({required this.results, this.next, this.previous});

  factory ApiPage.fromResponse(
    Object? data,
    T Function(Map<String, dynamic>) parser,
  ) {
    final map = jsonMap(data);
    final source =
        map.containsKey('results') ? jsonList(map['results']) : jsonList(data);
    return ApiPage<T>(
      results: [for (final item in source) parser(jsonMap(item))],
      next: map['next']?.toString(),
      previous: map['previous']?.toString(),
    );
  }

  final List<T> results;
  final String? next;
  final String? previous;
}
