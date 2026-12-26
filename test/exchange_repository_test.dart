import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/exchange/data/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';

String validExchangeJson() => '''
{
  "result": "success",
  "base_code": "PEN",
  "time_last_update_unix": 1798243351,
  "rates": {"PEN": 1, "USD": 0.2685}
}
''';

void main() {
  test('200 válido transforma JSON en ExchangeRate', () async {
    final repository = ExchangeRateRepository(
      client: MockClient(
        (request) async => http.Response(validExchangeJson(), 200),
      ),
    );

    final rate = await repository.fetchPenToUsd();

    expect(rate.base, 'PEN');
    expect(rate.target, 'USD');
    expect(rate.rate, closeTo(0.2685, 0.0001));
  });

  test('500 reintenta una vez', () async {
    var calls = 0;
    final repository = ExchangeRateRepository(
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 500);
      }),
    );

    await expectLater(
      repository.fetchPenToUsd(),
      throwsA(
        isA<ExchangeException>().having(
          (e) => e.reason,
          'reason',
          ExchangeFailureReason.server,
        ),
      ),
    );
    expect(calls, 2);
  });

  test('401 no reintenta', () async {
    var calls = 0;
    final repository = ExchangeRateRepository(
      client: MockClient((request) async {
        calls++;
        return http.Response('{}', 401);
      }),
    );

    await expectLater(
      repository.fetchPenToUsd(),
      throwsA(
        isA<ExchangeException>().having(
          (e) => e.reason,
          'reason',
          ExchangeFailureReason.unauthorized,
        ),
      ),
    );
    expect(calls, 1);
  });

  test('JSON inválido produce invalidResponse', () async {
    final repository = ExchangeRateRepository(
      client: MockClient((request) async => http.Response('{broken', 200)),
    );

    await expectLater(
      repository.fetchPenToUsd(),
      throwsA(
        isA<ExchangeException>().having(
          (e) => e.reason,
          'reason',
          ExchangeFailureReason.invalidResponse,
        ),
      ),
    );
  });

  test('falta USD produce invalidResponse', () async {
    final repository = ExchangeRateRepository(
      client: MockClient(
        (request) async => http.Response(
          '{"result":"success","base_code":"PEN","time_last_update_unix":1,"rates":{"EUR":0.2}}',
          200,
        ),
      ),
    );

    await expectLater(
      repository.fetchPenToUsd(),
      throwsA(
        isA<ExchangeException>().having(
          (e) => e.reason,
          'reason',
          ExchangeFailureReason.invalidResponse,
        ),
      ),
    );
  });

  test('falla de red reintenta una vez', () async {
    var calls = 0;
    final repository = ExchangeRateRepository(
      client: MockClient((request) async {
        calls++;
        throw http.ClientException('sin red');
      }),
    );

    await expectLater(
      repository.fetchPenToUsd(),
      throwsA(
        isA<ExchangeException>().having(
          (e) => e.reason,
          'reason',
          ExchangeFailureReason.network,
        ),
      ),
    );
    expect(calls, 2);
  });

  test('consulta agrega clave única para evitar caché', () async {
    Uri? requestedUri;
    final repository = ExchangeRateRepository(
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(validExchangeJson(), 200);
      }),
    );

    await repository.fetchPenToUsd();

    expect(requestedUri, isNotNull);
    expect(requestedUri!.queryParameters['_'], isNotEmpty);
  });
}
