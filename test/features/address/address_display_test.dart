import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_test/features/address/address_display.dart';

void main() {
  group('formatAddressForCell', () {
    test('короткий адрес не изменяется', () {
      const address = '0x1234';

      expect(formatAddressForCell(address, 1.0), address);
      expect(formatAddressForCell(address, 2.0), address);
    });

    test(
      'граница: основная часть ровно 12 символов не сокращается',
      () {
        const address = '0x123456789012';

        expect(formatAddressForCell(address, 1.0), address);
      },
    );

    test(
      'длинный адрес с 0x сокращается как 6 + 4 при textScaleFactor < 1.6',
      () {
        const address = '0x1234567890abcdef1234567890abcdef12345678';

        expect(formatAddressForCell(address, 1.0), '0x123456…5678');
        expect(formatAddressForCell(address, 1.59), '0x123456…5678');
      },
    );

    test(
      'длинный адрес с 0x сокращается как 4 + 4 при textScaleFactor >= 1.6',
      () {
        const address = '0x1234567890abcdef1234567890abcdef12345678';

        expect(formatAddressForCell(address, 1.6), '0x1234…5678');
        expect(formatAddressForCell(address, 2.0), '0x1234…5678');
      },
    );

    test('адрес без 0x тоже сокращается', () {
      const address = 'abcdefghijklmnopqrstuvwxyz';

      expect(formatAddressForCell(address, 1.0), 'abcdef…wxyz');
      expect(formatAddressForCell(address, 2.0), 'abcd…wxyz');
    });

    test('префикс 0x не теряется при сокращении', () {
      const address = '0x1234567890abcdef1234567890abcdef12345678';

      expect(formatAddressForCell(address, 1.0).startsWith('0x'), isTrue);
      expect(formatAddressForCell(address, 2.0).startsWith('0x'), isTrue);
    });
  });
}
