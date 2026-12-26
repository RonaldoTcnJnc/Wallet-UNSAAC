import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../../domain/entities/weather.dart';
import '../../domain/failures/weather_failure.dart';
import '../../domain/repositories/weather_repository.dart';
import '../open_meteo_mapper.dart';

class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    http.Client? client,
    String? apiKey,
    this.requireApiKey = false,
  }) : _client = client ?? http.Client(),
       _apiKey = apiKey ?? ApiConfig.openMeteoApiKey;

  final http.Client _client;
  final String _apiKey;
  final bool requireApiKey;

  @override
  Future<Weather> fetchWeather() async {
    final uri = Uri.parse(ApiConfig.openMeteoBaseUrl).replace(
      path: '/v1/forecast',
      queryParameters: {
        'latitude': ApiConfig.latitude.toString(),
        'longitude': ApiConfig.longitude.toString(),
        'current':
            'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'timezone': ApiConfig.timezone,
        '_': DateTime.now().microsecondsSinceEpoch.toString(),
      },
    );

    try {
      return await _request(uri);
    } on WeatherException catch (error) {
      if (error.reason == WeatherFailureReason.server) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        return _request(uri);
      }
      rethrow;
    } on TimeoutException {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      try {
        return await _request(uri);
      } catch (_) {
        throw const WeatherException(
          WeatherFailureReason.timeout,
          'El servicio tardó demasiado en responder.',
        );
      }
    } on http.ClientException {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      try {
        return await _request(uri);
      } catch (_) {
        throw const WeatherException(
          WeatherFailureReason.network,
          'Sin conexión con el servicio externo.',
        );
      }
    } catch (_) {
      throw const WeatherException(
        WeatherFailureReason.unknown,
        'No fue posible procesar la respuesta del clima.',
      );
    }
  }

  Future<Weather> _request(Uri uri) async {
    if (requireApiKey && _apiKey.trim().isEmpty) {
      throw const WeatherException(
        WeatherFailureReason.unauthorized,
        'Falta la credencial del servicio.',
      );
    }

    final headers = <String, String>{'Accept': 'application/json'};

    if (_apiKey.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_apiKey';
    }

    final response = await _client
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 8));

    switch (response.statusCode) {
      case 200:
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          return OpenMeteoMapper.fromJson(
            decoded is Map<String, dynamic> ? decoded : null,
          );
        } on FormatException {
          throw const WeatherException(
            WeatherFailureReason.invalidResponse,
            'El servicio respondió con datos no válidos.',
          );
        }
      case 401:
        throw const WeatherException(
          WeatherFailureReason.unauthorized,
          'Revisa la credencial del servicio.',
        );
      case 403:
        throw const WeatherException(
          WeatherFailureReason.forbidden,
          'El servicio rechazó el acceso.',
        );
      case 404:
        throw const WeatherException(
          WeatherFailureReason.notFound,
          'El recurso climático no existe.',
        );
      case >= 500:
        throw const WeatherException(
          WeatherFailureReason.server,
          'El servicio no está disponible.',
        );
      default:
        throw const WeatherException(
          WeatherFailureReason.unknown,
          'No fue posible consultar el clima.',
        );
    }
  }
}
