import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/config.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/project.dart';

/// Dilempar saat server membalas dengan status di luar 2xx.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  /// Pesan ramah pengguna. Body mentah tidak ditampilkan karena bisa berisi
  /// halaman error HTML atau stack trace saat DEBUG Django menyala.
  String get userMessage {
    switch (statusCode) {
      case 400:
        return 'Data yang dikirim ditolak server, periksa lagi isiannya.';
      case 401:
        return 'Sesi login tidak valid, silakan login lagi.';
      case 403:
        return 'Akun ini tidak punya izin untuk aksi tersebut.';
      case 404:
        return 'Data yang diminta tidak ditemukan.';
      default:
        return statusCode >= 500
            ? 'Server sedang bermasalah (kode $statusCode).'
            : 'Permintaan gagal (kode $statusCode).';
    }
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Teks error untuk ditampilkan ke pengguna, termasuk saat server tak terjangkau.
String describeError(Object error) => error is ApiException
    ? error.userMessage
    : 'Tidak dapat terhubung ke server.';

/// Klien HTTP untuk backend Django REST Framework MyPortfolio.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<Project>> getProjects() =>
      _getList('/api/v1/projects/', Project.fromJson);

  Future<Project> createProject(Project project, {required String token}) =>
      _post('/api/v1/projects/', project.toJson(), token, Project.fromJson);

  Future<List<Experience>> getExperiences() =>
      _getList('/api/v1/experiences/', Experience.fromJson);

  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) => _post(
    '/api/v1/experiences/',
    experience.toJson(),
    token,
    Experience.fromJson,
  );

  Future<void> deleteExperience(String id, {required String token}) async {
    final response = await _client.delete(
      _uri('/api/v1/experiences/$id/'),
      headers: {'Authorization': 'Token $token'},
    );
    _ensureSuccess(response);
  }

  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );
    _ensureSuccess(response);

    final decoded = _decode(response) as Map<String, dynamic>;
    return decoded['token'] as String;
  }

  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: {'Authorization': 'Token $token'},
    );
    _ensureSuccess(response);
  }

  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await _client.get(
      _uri(path),
      headers: const {'Accept': 'application/json'},
    );
    _ensureSuccess(response);

    final decoded = _decode(response) as List<dynamic>;
    return decoded
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<T> _post<T>(
    String path,
    Map<String, dynamic> body,
    String token,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await _client.post(
      _uri(path),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(body),
    );
    _ensureSuccess(response);

    return fromJson(_decode(response) as Map<String, dynamic>);
  }

  // DRF tidak mengirim charset, sedangkan response.body membaca latin1
  // kalau charset kosong. Bytes-nya didekode manual sebagai UTF-8.
  dynamic _decode(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes));

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }
}
