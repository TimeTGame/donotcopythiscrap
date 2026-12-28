Map<String, dynamic> jsonMap(Object? value) =>
    value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

List<dynamic> jsonList(Object? value) => value is List ? value : const [];

String jsonString(Object? value, [String fallback = '']) =>
    value == null ? fallback : value.toString();

int jsonInt(Object? value, [int fallback = 0]) =>
    value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? fallback;

double? jsonDoubleOrNull(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

bool jsonBool(Object? value, [bool fallback = false]) =>
    value is bool ? value : fallback;

DateTime? jsonDate(Object? value) =>
    value == null ? null : DateTime.tryParse(value.toString());

String? firstNonEmpty(Iterable<Object?> values) {
  for (final value in values) {
    final text = value?.toString().trim() ?? '';
    if (text.isNotEmpty && text != 'null') return text;
  }
  return null;
}
