import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'localization ARB files contain valid JSON and matching message keys',
    () {
      final decoded = <String, Map<String, dynamic>>{};
      for (final path in ['lib/l10n/app_en.arb', 'lib/l10n/app_ru.arb']) {
        final source = File(path).readAsStringSync();
        expect(() => jsonDecode(source), returnsNormally, reason: path);
        decoded[path] = (jsonDecode(source) as Map).cast<String, dynamic>();
      }

      Set<String> messageKeys(Map<String, dynamic> values) =>
          values.keys.where((key) => !key.startsWith('@')).toSet();

      expect(
        messageKeys(decoded['lib/l10n/app_en.arb']!),
        messageKeys(decoded['lib/l10n/app_ru.arb']!),
      );
    },
  );
}
