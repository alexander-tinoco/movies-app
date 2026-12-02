import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// Error de la API con el formato { error: { code, message, details } }.
class ApiException implements Exception {
  ApiException(this.status, this.code, this.message, [this.details]);

  final int status;
  final String code;
  final String message;
  final Object? details;

  bool get isNetwork => status == 0;

  /// Mensajes por campo cuando el backend responde 422.
  Map<String, String> get fieldErrors {
    final out = <String, String>{};
    if (details is List) {
      for (final d in details as List) {
        if (d is Map && d['field'] != null) out[d['field'] as String] ??= d['message'] as String;
      }
    }
    return out;
  }

  @override
  String toString() => message;
}

/// Cliente HTTP mínimo: agrega el token Bearer, decodifica JSON y convierte
/// cualquier error (de red o de la API) en ApiException.
class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? token;
  void Function()? onUnauthorized;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, Object?>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && '$v'.isNotEmpty) q[k] = '$v';
    });
    return Uri.parse('$apiUrl$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<dynamic> get(String path, [Map<String, Object?>? query]) =>
      _send(() => _client.get(_uri(path, query), headers: _headers));
  Future<dynamic> post(String path, [Object? body]) =>
      _send(() => _client.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));
  Future<dynamic> put(String path, [Object? body]) =>
      _send(() => _client.put(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));
  Future<dynamic> patch(String path, [Object? body]) =>
      _send(() => _client.patch(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));
  Future<dynamic> delete(String path) => _send(() => _client.delete(_uri(path), headers: _headers));

  /// Igual que [post] pero devuelve el cuerpo también en 4xx (para la validación de boletos).
  Future<(int, Map<String, dynamic>)> postRaw(String path, Object body) async {
    try {
      final res = await _client
          .post(_uri(path), headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      final decoded = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(res.bodyBytes));
      if (res.statusCode == 401 || res.statusCode == 403) throw _toError(res.statusCode, decoded);
      return (res.statusCode, decoded as Map<String, dynamic>);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(0, 'NETWORK', 'Sin conexión con el servidor. Revisa tu red e inténtalo de nuevo.');
    }
  }

  Future<dynamic> _send(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException(0, 'TIMEOUT', 'El servidor tardó demasiado en responder.');
    } catch (_) {
      throw ApiException(0, 'NETWORK', 'Sin conexión con el servidor. Revisa tu red e inténtalo de nuevo.');
    }
    final dynamic body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final err = _toError(res.statusCode, body);
    if (res.statusCode == 401 && token != null) onUnauthorized?.call();
    throw err;
  }

  ApiException _toError(int status, dynamic body) {
    if (body is Map && body['error'] is Map) {
      final e = body['error'] as Map;
      return ApiException(status, '${e['code']}', '${e['message']}', e['details']);
    }
    return ApiException(status, 'HTTP_$status', 'Ocurrió un error ($status).');
  }
}
