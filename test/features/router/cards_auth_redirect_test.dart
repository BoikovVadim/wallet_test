import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_test/features/router/cards_auth_redirect.dart';

void main() {
  group('cardsAuthRedirect', () {
    test(
      'не авторизован, заходит в /cards/... — редирект на /onboarding с '
      'закодированным next',
      () {
        final result = cardsAuthRedirect(
          Uri.parse('/cards/card_1/issue?step=2'),
          false,
        );

        expect(
          result,
          '/onboarding?next=%2Fcards%2Fcard_1%2Fissue%3Fstep%3D2',
        );
      },
    );

    test(
      'не авторизован, заходит в голый /cards — тоже редирект с next',
      () {
        final result = cardsAuthRedirect(Uri.parse('/cards'), false);

        expect(result, '/onboarding?next=%2Fcards');
      },
    );

    test(
      'авторизован, на /onboarding с безопасным next — возвращает next',
      () {
        final result = cardsAuthRedirect(
          Uri.parse(
            '/onboarding?next=%2Fcards%2Fcard_1%2Fissue%3Fstep%3D2',
          ),
          true,
        );

        expect(result, '/cards/card_1/issue?step=2');
      },
    );

    test(
      'авторизован, на /onboarding с внешним next — возвращает /cards',
      () {
        final result = cardsAuthRedirect(
          Uri.parse('/onboarding?next=https%3A%2F%2Fevil.com'),
          true,
        );

        expect(result, '/cards');
      },
    );

    test(
      'авторизован, на /onboarding с protocol-relative внешним next — '
      '/cards',
      () {
        final result = cardsAuthRedirect(
          Uri.parse('/onboarding?next=%2F%2Fevil.com%2Fpath'),
          true,
        );

        expect(result, '/cards');
      },
    );

    test(
      'авторизован, на /onboarding с относительным next вне /cards — '
      '/cards',
      () {
        final result = cardsAuthRedirect(
          Uri.parse('/onboarding?next=%2Fsettings'),
          true,
        );

        expect(result, '/cards');
      },
    );

    test('авторизован, на /onboarding без next — /cards', () {
      final result = cardsAuthRedirect(Uri.parse('/onboarding'), true);

      expect(result, '/cards');
    });

    test('авторизован, на /onboarding с пустым next — /cards', () {
      final result = cardsAuthRedirect(Uri.parse('/onboarding?next='), true);

      expect(result, '/cards');
    });

    test('авторизован, на /onboarding с битым next — /cards', () {
      final result = cardsAuthRedirect(
        Uri.parse('/onboarding?next=%GG'),
        true,
      );

      expect(result, '/cards');
    });

    test('не авторизован, уже на /onboarding — null (без redirect loop)', () {
      final result = cardsAuthRedirect(Uri.parse('/onboarding'), false);

      expect(result, isNull);
    });

    test('авторизован, на /cards — null', () {
      final result = cardsAuthRedirect(Uri.parse('/cards'), true);

      expect(result, isNull);
    });

    test('авторизован, на /cards/card_1/issue — null', () {
      final result = cardsAuthRedirect(
        Uri.parse('/cards/card_1/issue'),
        true,
      );

      expect(result, isNull);
    });

    test('не авторизован, на /wallet — null (не /cards и не /onboarding)', () {
      final result = cardsAuthRedirect(Uri.parse('/wallet'), false);

      expect(result, isNull);
    });

    test('авторизован, на /wallet — null', () {
      final result = cardsAuthRedirect(Uri.parse('/wallet'), true);

      expect(result, isNull);
    });
  });
}
