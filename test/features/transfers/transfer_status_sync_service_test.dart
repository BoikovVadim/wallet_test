import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_test/core/dev_stubs/in_memory_transfer_repository.dart';
import 'package:wallet_test/core/errors/app_exception.dart';
import 'package:wallet_test/core/network/api_client.dart';
import 'package:wallet_test/features/transfers/transfer.dart';
import 'package:wallet_test/features/transfers/transfer_status_sync_service.dart';

import '../../fakes/fake_http_client_adapter.dart';

const Transfer _transfer = Transfer(
  id: 'transfer_1',
  network: 'Ethereum',
  txHash: '0x1234abcd',
);

TransferStatusSyncService _buildService(
  FakeHttpClientAdapter adapter,
  InMemoryTransferRepository repository,
) {
  final dio = Dio()..httpClientAdapter = adapter;

  return TransferStatusSyncService(
    api: ApiClient(dio: dio),
    repository: repository,
  );
}

void main() {
  group('TransferStatusSyncService.sync', () {
    test(
      '429, затем 200 — ровно 2 HTTP-вызова, БД обновилась 1 раз, статус confirmed',
      () async {
        final adapter = FakeHttpClientAdapter([
          HttpOutcome(429),
          HttpOutcome(200, body: {'status': 'confirmed'}),
        ]);
        final repository = InMemoryTransferRepository();
        final service = _buildService(adapter, repository);

        final result = await service.sync(_transfer);

        expect(adapter.calls, hasLength(2));
        expect(repository.applyCalls, 1);
        expect(result, TransferStatus.confirmed);
      },
    );

    test(
      '401 — ровно 1 HTTP-вызов, без retry, БД не обновлялась, код unauthorized',
      () async {
        final adapter = FakeHttpClientAdapter([HttpOutcome(401)]);
        final repository = InMemoryTransferRepository();
        final service = _buildService(adapter, repository);

        await expectLater(
          () => service.sync(_transfer),
          throwsA(
            isA<TransferSyncException>().having(
              (e) => e.code,
              'code',
              'unauthorized',
            ),
          ),
        );

        expect(adapter.calls, hasLength(1));
        expect(repository.applyCalls, 0);
      },
    );

    test(
      '500 — ровно 1 HTTP-вызов, без retry, код internal',
      () async {
        final adapter = FakeHttpClientAdapter([HttpOutcome(500)]);
        final repository = InMemoryTransferRepository();
        final service = _buildService(adapter, repository);

        await expectLater(
          () => service.sync(_transfer),
          throwsA(
            isA<TransferSyncException>().having(
              (e) => e.code,
              'code',
              'internal',
            ),
          ),
        );

        expect(adapter.calls, hasLength(1));
      },
    );

    test(
      '429, 429, 429 — ровно 3 HTTP-вызова, код rateLimited',
      () async {
        final adapter = FakeHttpClientAdapter([
          HttpOutcome(429),
          HttpOutcome(429),
          HttpOutcome(429),
        ]);
        final repository = InMemoryTransferRepository();
        final service = _buildService(adapter, repository);

        await expectLater(
          () => service.sync(_transfer),
          throwsA(
            isA<TransferSyncException>().having(
              (e) => e.code,
              'code',
              'rateLimited',
            ),
          ),
        );

        expect(adapter.calls, hasLength(3));
      },
    );

    test(
      'HTTP 200, но БД падает — код localPersistenceFailed, успех не возвращается',
      () async {
        final adapter = FakeHttpClientAdapter([
          HttpOutcome(200, body: {'status': 'confirmed'}),
        ]);
        final repository = InMemoryTransferRepository()..shouldFail = true;
        final service = _buildService(adapter, repository);

        await expectLater(
          () => service.sync(_transfer),
          throwsA(
            isA<TransferSyncException>().having(
              (e) => e.code,
              'code',
              'localPersistenceFailed',
            ),
          ),
        );

        expect(adapter.calls, hasLength(1));
      },
    );

    test(
      'Idempotency-Key присутствует, формат network:txHash, network в нижнем регистре',
      () async {
        final adapter = FakeHttpClientAdapter([
          HttpOutcome(200, body: {'status': 'confirmed'}),
        ]);
        final repository = InMemoryTransferRepository();
        final service = _buildService(adapter, repository);

        await service.sync(_transfer);

        expect(adapter.calls, hasLength(1));
        expect(
          adapter.calls.single.headers['Idempotency-Key'],
          'ethereum:0x1234abcd',
        );
      },
    );

    test('Idempotency-Key стабилен на каждой повторной попытке', () async {
      final adapter = FakeHttpClientAdapter([
        HttpOutcome(429),
        HttpOutcome(200, body: {'status': 'confirmed'}),
      ]);
      final repository = InMemoryTransferRepository();
      final service = _buildService(adapter, repository);

      const transfer = Transfer(
        id: 'transfer_2',
        network: 'BSC',
        txHash: '0xAAbb',
      );

      await service.sync(transfer);

      expect(adapter.calls, hasLength(2));
      final keys = adapter.calls
          .map((call) => call.headers['Idempotency-Key'])
          .toSet();
      expect(keys, {'bsc:0xAAbb'});
    });

    test('404 — без retry, код notFound', () async {
      final adapter = FakeHttpClientAdapter([HttpOutcome(404)]);
      final repository = InMemoryTransferRepository();
      final service = _buildService(adapter, repository);

      await expectLater(
        () => service.sync(_transfer),
        throwsA(
          isA<TransferSyncException>().having(
            (e) => e.code,
            'code',
            'notFound',
          ),
        ),
      );

      expect(adapter.calls, hasLength(1));
    });

    test('409 — без retry, код conflict', () async {
      final adapter = FakeHttpClientAdapter([HttpOutcome(409)]);
      final repository = InMemoryTransferRepository();
      final service = _buildService(adapter, repository);

      await expectLater(
        () => service.sync(_transfer),
        throwsA(
          isA<TransferSyncException>().having(
            (e) => e.code,
            'code',
            'conflict',
          ),
        ),
      );

      expect(adapter.calls, hasLength(1));
    });

    test('503 — ретраится и в итоге даёт код serverUnavailable', () async {
      final adapter = FakeHttpClientAdapter([
        HttpOutcome(503),
        HttpOutcome(503),
        HttpOutcome(503),
      ]);
      final repository = InMemoryTransferRepository();
      final service = _buildService(adapter, repository);

      await expectLater(
        () => service.sync(_transfer),
        throwsA(
          isA<TransferSyncException>().having(
            (e) => e.code,
            'code',
            'serverUnavailable',
          ),
        ),
      );

      expect(adapter.calls, hasLength(3));
    });

    test(
      'запрос отменён через CancelToken — без retry, без записи в БД, CancelException',
      () async {
        final adapter = FakeHttpClientAdapter([
          HttpOutcome(200, body: {'status': 'confirmed'}),
        ]);
        final repository = InMemoryTransferRepository();
        final service = _buildService(adapter, repository);

        final cancelToken = CancelToken();
        cancelToken.cancel();

        await expectLater(
          () => service.sync(_transfer, cancelToken: cancelToken),
          throwsA(isA<CancelException>()),
        );

        expect(repository.applyCalls, 0);
      },
    );
  });
}
