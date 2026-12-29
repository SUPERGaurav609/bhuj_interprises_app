import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException({required this.statusCode, required this.message});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  Future<Map<String, dynamic>> get(String path, {String? token}) async {
    return _send(method: 'GET', path: path, token: token);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    return _send(method: 'POST', path: path, body: body, token: token);
  }

  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    return _send(method: 'PUT', path: path, body: body, token: token);
  }

  Future<Map<String, dynamic>> delete(String path, {String? token}) async {
    return _send(method: 'DELETE', path: path, token: token);
  }

  Future<Map<String, dynamic>> uploadMultipart({
    required String method,
    required String path,
    required Map<String, String> fields,
    File? file,
    String fileField = 'avatar',
    String? token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final client = HttpClient()..connectionTimeout = ApiConfig.requestTimeout;
    final boundary = '----BhujBoundary${DateTime.now().millisecondsSinceEpoch}';

    try {
      final request = await client
          .openUrl(method, uri)
          .timeout(ApiConfig.requestTimeout);

      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      for (final entry in fields.entries) {
        request.write('--$boundary\r\n');
        request.write(
          'Content-Disposition: form-data; name="${entry.key}"\r\n\r\n',
        );
        request.write('${entry.value}\r\n');
      }

      if (file != null && await file.exists()) {
        final fileName = file.uri.pathSegments.isNotEmpty
            ? file.uri.pathSegments.last
            : 'avatar.jpg';
        final ext = fileName.toLowerCase();
        final mime = ext.endsWith('.png') ? 'image/png' : 'image/jpeg';
        request.write('--$boundary\r\n');
        request.write(
          'Content-Disposition: form-data; name="$fileField"; filename="$fileName"\r\n',
        );
        request.write('Content-Type: $mime\r\n\r\n');
        request.add(await file.readAsBytes());
        request.write('\r\n');
      }

      request.write('--$boundary--\r\n');

      final response = await request.close().timeout(ApiConfig.requestTimeout);
      final rawBody = await response.transform(utf8.decoder).join();

      Map<String, dynamic> decoded = {};
      if (rawBody.trim().isNotEmpty) {
        final parsed = jsonDecode(rawBody);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final message = decoded['message']?.toString().trim();
      throw ApiException(
        statusCode: response.statusCode,
        message: (message != null && message.isNotEmpty)
            ? message
            : 'Upload failed (${response.statusCode})',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        message: 'Unable to reach server. Check your internet or API URL.',
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Server request timed out. Please try again.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _send({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final client = HttpClient()..connectionTimeout = ApiConfig.requestTimeout;

    try {
      final request = await client
          .openUrl(method, uri)
          .timeout(ApiConfig.requestTimeout);

      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      if (body != null) {
        request.add(utf8.encode(jsonEncode(body)));
      }

      final response = await request.close().timeout(ApiConfig.requestTimeout);
      final rawBody = await response.transform(utf8.decoder).join();

      Map<String, dynamic> decoded = {};
      if (rawBody.trim().isNotEmpty) {
        final parsed = jsonDecode(rawBody);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final message = decoded['message']?.toString().trim();
      throw ApiException(
        statusCode: response.statusCode,
        message: (message != null && message.isNotEmpty)
            ? message
            : 'Request failed (${response.statusCode})',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 0,
        message: 'Unable to reach server. Check your internet or API URL.',
      );
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Server request timed out. Please try again.',
      );
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        message: 'Invalid response received from server.',
      );
    } finally {
      client.close(force: true);
    }
  }
}
