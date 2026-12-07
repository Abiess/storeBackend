import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

  static const maxAttachmentBytes = 5 * 1024 * 1024;

  Future<T> _send<T>(
    String method,
    String path,
    Future<T> Function(HttpClientResponse response) decode, {
    Json? body,
    Uint8List? bytes,
  }) async {
    const timeout = Duration(seconds: 30);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.openUrl(method, origin.resolve(path));
      request.followRedirects = false;
      request.headers.contentType = bytes == null
          ? ContentType.json
          : ContentType.binary;
      final token = _token;
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (bytes != null) {
        request.contentLength = bytes.length;
        request.add(bytes);
      } else if (body != null) {
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode);
      }
      return await decode(response).timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }

  Future<dynamic> _request(String method, String path, [Json? body]) =>
      _send(method, path, (response) async {
        final raw = await response.transform(utf8.decoder).join();
        return raw.isEmpty ? null : jsonDecode(raw);
      }, body: body);

  Future<void> uploadAttachment(String path, String name, Uint8List bytes) {
    final uri = Uri.parse(path);
    final upload = uri.replace(
      queryParameters: {...uri.queryParameters, 'name': name},
    );
    return _send(
      'POST',
      upload.toString(),
      (response) => response.drain<void>(),
      bytes: bytes,
    );
  }

  Future<Uint8List> downloadAttachment(String path) =>
      _send('GET', path, (response) async {
        final data = BytesBuilder(copy: false);
        await for (final chunk in response) {
          if (data.length + chunk.length > maxAttachmentBytes) {
            throw const ApiException(413);
          }
          data.add(chunk);
        }
        return data.takeBytes();
      });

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
