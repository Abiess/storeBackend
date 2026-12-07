import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  final int status;
  const ApiException(this.status);
}

class ConstructionApi {
  final Uri origin;
  String? _token;
  ConstructionApi({Uri? origin})
      : origin = origin ?? Uri.parse('https://api.markt.ma') {
    if (this.origin.scheme != 'https') {
      throw ArgumentError('HTTPS required');
    }
  }

  Future<dynamic> _request(String method, String path,
      [Map<String, dynamic>? body]) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.openUrl(method, origin.resolve(path));
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      if (_token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      }
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close().timeout(const Duration(seconds: 20));
      final raw = await response.transform(utf8.decoder).join()
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401) _token = null;
        throw ApiException(response.statusCode);
      }
      return raw.isEmpty ? null : jsonDecode(raw);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> login(String email, String password,
      {String? captchaToken}) async {
    _token = null;
    final result = await _request('POST', '/api/auth/login', {
      'email': email.trim(),
      'password': password,
      if (captchaToken != null) 'captchaToken': captchaToken,
    });
    final token = result is Map ? result['token'] : null;
    if (token is! String || token.isEmpty) throw const FormatException('Missing token');
    _token = token;
  }

  void logout() => _token = null;

  Future<List<dynamic>> projects() async =>
      (await _request('GET', '/api/construction/projects')) as List<dynamic>;

  Future<dynamic> createProject(String name, String currency) =>
      _request('POST', '/api/construction/projects', {
        'name': name, 'currency': currency,
      });
}
