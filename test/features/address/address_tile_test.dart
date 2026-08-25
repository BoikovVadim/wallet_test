import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import 'package:wallet_test/core/dev_stubs/in_memory_address_repository.dart';
import 'package:wallet_test/features/address/address_repository.dart';
import 'package:wallet_test/features/address/address_tile.dart';
import 'package:wallet_test/features/address/address_tile_bloc.dart';

import '../../helpers/test_get_it.dart';

const String _kTestAddress = '0x1234567890abcdef1234567890abcdef12345678';

Widget _wrap(Widget child, {double textScaleFactor = 1.0}) {
  return MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(textScaleFactor),
        ),
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('AddressTile рендерится с сетью и адресом', (tester) async {
    await testWithGetIt(() async {
      await tester.pumpWidget(
        _wrap(const AddressTile(address: _kTestAddress, network: 'Ethereum')),
      );

      expect(find.text('Ethereum'), findsOneWidget);
      expect(find.byIcon(Icons.copy), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('нет overflow при textScaleFactor 2.0', (tester) async {
    await testWithGetIt(() async {
      await tester.pumpWidget(
        _wrap(
          const AddressTile(address: _kTestAddress, network: 'Ethereum'),
          textScaleFactor: 2.0,
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  testWidgets(
    'нажатие на кнопку вызывает IAddressRepository.copyAddress',
    (tester) async {
      await testWithGetIt(() async {
        await tester.pumpWidget(
          _wrap(
            const AddressTile(address: _kTestAddress, network: 'Ethereum'),
          ),
        );

        final repository =
            GetIt.instance<IAddressRepository>() as InMemoryAddressRepository;

        await tester.tap(find.byType(IconButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(repository.copyCalls, 1);
        expect(repository.lastAddress, _kTestAddress);
      });
    },
  );

  testWidgets('успешное копирование показывает copied state', (
    tester,
  ) async {
    await testWithGetIt(() async {
      await tester.pumpWidget(
        _wrap(const AddressTile(address: _kTestAddress, network: 'Ethereum')),
      );

      await tester.tap(find.byType(IconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.copy), findsNothing);
    });
  });

  testWidgets('ошибка копирования показывает error state', (tester) async {
    await testWithGetIt(() async {
      await tester.pumpWidget(
        _wrap(const AddressTile(address: _kTestAddress, network: 'Ethereum')),
      );

      final repository =
          GetIt.instance<IAddressRepository>() as InMemoryAddressRepository;
      repository.shouldFail = true;

      await tester.tap(find.byType(IconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });
  });

  testWidgets(
    'состояние сбрасывается через 1500ms после успешного копирования',
    (tester) async {
      await testWithGetIt(() async {
        await tester.pumpWidget(
          _wrap(
            const AddressTile(address: _kTestAddress, network: 'Ethereum'),
          ),
        );

        await tester.tap(find.byType(IconButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byIcon(Icons.check), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 1600));

        expect(find.byIcon(Icons.copy), findsOneWidget);
      });
    },
  );

  testWidgets(
    'BLoC закрывается и отменяет отложенный таймер после dispose виджета',
    (tester) async {
      await testWithGetIt(() async {
        final repository = InMemoryAddressRepository();
        final bloc = AddressTileBloc(repository: repository);

        GetIt.instance.unregister<AddressTileBloc>();
        GetIt.instance.registerFactory<AddressTileBloc>(() => bloc);

        await tester.pumpWidget(
          _wrap(
            const AddressTile(address: _kTestAddress, network: 'Ethereum'),
          ),
        );

        await tester.tap(find.byType(IconButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byIcon(Icons.check), findsOneWidget);
        expect(bloc.isClosed, isFalse);

        await tester.pumpWidget(const SizedBox.shrink());

        // BLoC.close() закрывает внутренние StreamController'ы, что требует
        // настоящего витка event loop, а не только прокрутки фейкового
        // времени tester.pump() — поэтому ждём в реальном async-контексте.
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });

        expect(bloc.isClosed, isTrue);

        // Если бы таймер сброса не отменялся в close(), он выстрелил бы
        // здесь и попытался добавить событие в уже закрытый BLoC.
        await tester.pump(const Duration(milliseconds: 2000));

        expect(tester.takeException(), isNull);
      });
    },
  );
}
