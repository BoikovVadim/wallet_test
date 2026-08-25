import 'package:dio/dio.dart';

import 'package:wallet_test/core/errors/app_exception.dart';
import 'package:wallet_test/core/network/api_client.dart';
import 'package:wallet_test/features/transfers/transfer.dart';
import 'package:wallet_test/features/transfers/transfer_repository.dart';

const int _maxAttempts = 3;
const List<Duration> _retryDelays = [
  Duration(milliseconds: 200),
  Duration(milliseconds: 500),
];

const List<int> _retryableStatusCodes = [408, 429, 503];
const List<DioExceptionType> _retryableExceptionTypes = [
  DioExceptionType.connectionTimeout,
  DioExceptionType.connectionError,
  DioExceptionType.receiveTimeout,
  DioExceptionType.sendTimeout,
];

class TransferStatusSyncService {
  TransferStatusSyncService({
    required ApiClient api,
    required ITransferRepository repository,
  })  : _api = api,
        _repository = repository;

  final ApiClient _api;
  final ITransferRepository _repository;

  Future<TransferStatus> sync(
    Transfer transfer, {
    CancelToken? cancelToken,
  }) async {
    final idempotencyKey = '${transfer.network.toLowerCase()}:${transfer.txHash}';

    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      final isLastAttempt = attempt == _maxAttempts - 1;

      try {
        final response = await _api.dio.get<Map<String, dynamic>>(
          '/v1/transfers/${transfer.txHash}/status',
          cancelToken: cancelToken,
          options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        );

        final status = TransferStatus.fromName(
          response.data?['status'] as String? ?? 'unknown',
        );

        try {
          await _repository.applyStatus(transfer, status, DateTime.now());
        } catch (_) {
          throw const TransferSyncException(code: 'localPersistenceFailed');
        }

        return status;
      } on DioException catch (error) {
        if (error.type == DioExceptionType.cancel) {
          throw const CancelException();
        }

        final statusCode = error.response?.statusCode;

        if (statusCode != null) {
          final canRetry = _retryableStatusCodes.contains(statusCode);

          if (!canRetry || isLastAttempt) {
            throw TransferSyncException(code: _codeForStatus(statusCode));
          }
        } else {
          final canRetry = _retryableExceptionTypes.contains(error.type);

          if (!canRetry || isLastAttempt) {
            throw const TransferSyncException(code: 'network');
          }
        }

        await Future<void>.delayed(_retryDelays[attempt]);
      }
    }

    throw const TransferSyncException(code: 'network');
  }

  String _codeForStatus(int statusCode) {
    switch (statusCode) {
      case 401:
        return 'unauthorized';
      case 404:
        return 'notFound';
      case 409:
        return 'conflict';
      case 408:
      case 429:
        return 'rateLimited';
      case 503:
        return 'serverUnavailable';
      case 500:
      default:
        return 'internal';
    }
  }
}
