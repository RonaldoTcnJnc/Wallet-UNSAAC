import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/entities/exchange_rate.dart';
import '../domain/failures/exchange_failure.dart';
import '../domain/repositories/exchange_repository.dart';
import 'exchange_rate_mapper.dart';

class ExchangeRateRepository implements ExchangeRepository {
  ExchangeRateRepository({
    http.Client? client,
    this.baseUrl = 'https://open.er-api.com/v6/latest/PEN',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  @override
  Future<ExchangeRate> fetchPenToUsd() async {
    final uri = Uri.parse(baseUrl);

    try {
      return await _request(uri);
    } on ExchangeException catch (error) {
      if (error.reason == ExchangeFailureReason.server) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        return _request(uri);
      }
      rethrow;
    } on TimeoutException {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      try {
        return await _request(uri);
      } catch (_) {
        throw const ExchangeException(
          ExchangeFailureReason.timeout,
          'El servicio de tipo de cambio tardó demasiado.',
        );
      }
    } on http.ClientException {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      try {
        return await _request(uri);
      } catch (_) {
        throw const ExchangeException(
          ExchangeFailureReason.network,
          'Sin conexión con el servicio de tipo de cambio.',
        );
      }
    }
  }

  Future<ExchangeRate> _request(Uri uri) async {
    final cacheBustedUri = uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        '_': DateTime.now().microsecondsSinceEpoch.toString(),
      },
    );
    final response = await _client
        .get(cacheBustedUri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 8));

    switch (response.statusCode) {
      case 200:
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          return ExchangeRateMapper.fromJson(
            decoded is Map<String, dynamic> ? decoded : null,
          );
        } on FormatException {
          throw const ExchangeException(
            ExchangeFailureReason.invalidResponse,
            'El tipo de cambio respondió con datos no válidos.',
          );
        }
      case 401:
        throw const ExchangeException(
          ExchangeFailureReason.unauthorized,
          'Revisa la credencial del servicio.',
        );
      case 403:
        throw const ExchangeException(
          ExchangeFailureReason.forbidden,
          'El servicio rechazó el acceso.',
        );
      case 404:
        throw const ExchangeException(
          ExchangeFailureReason.notFound,
          'El recurso de tipo de cambio no existe.',
        );
      case >= 500:
        throw const ExchangeException(
          ExchangeFailureReason.server,
          'El servicio de tipo de cambio no está disponible.',
        );
      default:
        throw const ExchangeException(
          ExchangeFailureReason.unknown,
          'No fue posible consultar el tipo de cambio.',
        );
    }
  }
}
