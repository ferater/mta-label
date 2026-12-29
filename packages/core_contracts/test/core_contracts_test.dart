import 'dart:typed_data';

import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:test/test.dart';

void main() {
  group('PluginRegistry', () {
    test('registers and resolves case-insensitively', () {
      final registry = PluginRegistry<String>();
      registry.register('ZPL', 'zpl-compiler');

      expect(registry.contains('zpl'), isTrue);
      expect(registry.find('Zpl'), equals('zpl-compiler'));
      expect(registry.getRequired('zpl'), equals('zpl-compiler'));
      expect(registry.registeredIds, equals(['zpl']));
    });

    test('fails fast on duplicate registration or missing plugin', () {
      final registry = PluginRegistry<int>();
      registry.register('tspl', 1);

      expect(() => registry.register('TSPL', 2), throwsStateError);
      expect(() => registry.register('   ', 3), throwsArgumentError);
      expect(() => registry.getRequired('unknown'), throwsStateError);
    });
  });

  group('MonochromeBitmap', () {
    test('inverts polarity cleanly without mutating original', () {
      final original = MonochromeBitmap(
        widthDots: 8,
        heightDots: 1,
        bytesPerRow: 1,
        bytes: Uint8List.fromList([0xF0]),
        polarity: MonochromeBitPolarity.oneIsBlack,
      );

      final inverted = original.withPolarity(MonochromeBitPolarity.zeroIsBlack);
      expect(original.bytes, equals([0xF0]));
      expect(inverted.bytes, equals([0x0F]));
      expect(original.toUpperHex(), equals('F0'));
      expect(inverted.toUpperHex(), equals('0F'));
    });
  });
}
