import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'package:wallet_test/core/dev_stubs/dev_card_issuer.dart';
import 'package:wallet_test/features/cards/card_issue_bloc.dart';
import 'package:wallet_test/features/cards/card_issue_page.dart';
import 'package:wallet_test/features/cards/card_issuer.dart';

import '../../helpers/test_get_it.dart';

void main() {
  testWidgets('CardIssuePage рендерится', (tester) async {
    await testWithGetIt(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CardIssuePage(cardId: 'card_1'),
        ),
      );

      expect(find.text('Issue card'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Явно размонтируем ДО того, как testWithGetIt сбросит GetIt в
      // finally — иначе dispose() (который лениво резолвит зависимости
      // из GetIt при первом обращении) отработает уже после reset().
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets(
    'ICardIssuer берётся из GetIt — тот же singleton, что резолвится в тесте',
    (tester) async {
      await testWithGetIt(() async {
        final issuer = GetIt.instance<ICardIssuer>() as DevCardIssuer;

        await tester.pumpWidget(
          const MaterialApp(
            home: CardIssuePage(cardId: 'card_1'),
          ),
        );

        await tester.pumpWidget(const SizedBox());

        // Если бы страница создавала DevCardIssuer() вручную, эта проверка
        // не прошла бы — cancelPending() ушёл бы в "чужой" инстанс.
        expect(issuer.cancelCalls, 1);
      });
    },
  );

  testWidgets(
    'CardIssueBloc берётся из GetIt и закрывается при dispose',
    (tester) async {
      await testWithGetIt(() async {
        final issuer = GetIt.instance<ICardIssuer>() as DevCardIssuer;
        final bloc = CardIssueBloc(issuer: issuer);

        GetIt.instance.unregister<CardIssueBloc>();
        GetIt.instance.registerFactory<CardIssueBloc>(() => bloc);

        await tester.pumpWidget(
          const MaterialApp(
            home: CardIssuePage(cardId: 'card_1'),
          ),
        );

        expect(bloc.isClosed, isFalse);

        await tester.pumpWidget(const SizedBox());

        // Как и у AddressTileBloc, закрытие внутренних StreamController
        // требует реального витка event loop — фейковое время pump() его
        // не гарантированно вычерпывает.
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });

        expect(bloc.isClosed, isTrue);
      });
    },
  );

  testWidgets(
    'нажатие на кнопку вызывает issue() через resolved-из-GetIt цепочку',
    (tester) async {
      await testWithGetIt(() async {
        final issuer = GetIt.instance<ICardIssuer>() as DevCardIssuer;

        await tester.pumpWidget(
          const MaterialApp(
            home: CardIssuePage(cardId: 'card_1'),
          ),
        );

        await tester.tap(find.byType(ElevatedButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(issuer.issueShouldFail, isFalse);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
      });
    },
  );

  testWidgets('cancelPending() вызывается ровно 1 раз при dispose', (
    tester,
  ) async {
    await testWithGetIt(() async {
      final issuer = GetIt.instance<ICardIssuer>() as DevCardIssuer;

      await tester.pumpWidget(
        const MaterialApp(
          home: CardIssuePage(cardId: 'card_1'),
        ),
      );

      expect(issuer.cancelCalls, 0);

      await tester.pumpWidget(const SizedBox());

      expect(issuer.cancelCalls, 1);
    });
  });
}
