import 'package:flutter_test/flutter_test.dart';

import '../tool/icon_tools.dart';

void main() {
  test('launcher icon default whitespace is reduced by half', () {
    expect(defaultSquareIconCanvasPixels, 1024);
    expect(defaultSquareIconContentPixels, 896);
    expect(
      (defaultSquareIconCanvasPixels - defaultSquareIconContentPixels) ~/ 2,
      64,
    );
  });
}
