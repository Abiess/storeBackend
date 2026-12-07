import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, dynamic>;

class ApiException implements Exception {
  final int status;
  const ApiException(this.status);
}

class ConstructionApi {
  ConstructionApi({Uri? origin})
    : origin =
          origin ??
          Uri.parse(
            const String.fromEnvironment(
              'HISABDAR_API_ORIGIN',
              defaultValue: 'https://api.markt.ma',
            ),
          ) {
    if (this.origin.scheme != 'https' ||
        this.origin.host.isEmpty ||
        this.origin.userInfo.isNotEmpty) {
      throw ArgumentError('An HTTPS API origin is required');
    }
  }

  final Uri origin;
  String? _token;
  static const _base = '/api/construction';
  static const projects = '$_base/projects';

  Future<dynamic> _request(String method, String path, [Json? body]) async {
    const timeout = Duration(seconds: 20);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.openUrl(method, origin.resolve(path));
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final token = _token;
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close().timeout(timeout);
      final raw = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode);
      }
      return raw.isEmpty ? null : jsonDecode(raw);
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> login(String username, String password) async {
    logout();
    final admin = username.contains('@');
    final result =
        await _request('POST', admin ? '/api/auth/login' : '$_base/login', {
              admin ? 'email' : 'username': username,
              'password': password,
            })
            as Json;
    final token = result['token'] as String?;
    if (token == null || token.isEmpty) {
      throw const FormatException('Missing token');
    }
    _token = token;
    try {
      final session = await _request('GET', '$_base/session') as Json;
      final canProvision = session['canProvision'] == true;
      if (admin && !canProvision) throw const ApiException(403);
      return canProvision;
    } catch (_) {
      logout();
      rethrow;
    }
  }

  void logout() => _token = null;

  Future<List<Json>> list(String path) async =>
      ((await _request('GET', path)) as List).cast<Json>();

  Future<void> save(String path, Json body, {bool update = false}) async {
    await _request(update ? 'PUT' : 'POST', path, body);
  }

  Future<void> delete(String path) async {
    await _request('DELETE', path);
  }

  Future<void> createAccount(Json body) => save('$_base/accounts', body);
}
