import 'dart:convert';

import 'package:http/http.dart' as http;
import 'local_database.dart';

import '../config/api_config.dart';
import '../models/post.dart';
import '../models/upload_file.dart';
import '../models/user.dart';

// ============================================================
// API SERVICE
// ============================================================

/// Error yang dikirim ketika request ke API gagal.
class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;

  ApiService({http.Client? client}) : client = client ?? http.Client();

  // ----------------------------------------------------------
  // 1. MENYIMPAN TOKEN
  // ----------------------------------------------------------

  Future<String?> getToken() async {
    final session = await LocalDatabase.instance.getSession();
    return session?['token'] as String?;
  }

  Future<void> saveToken(String token) async {
    final session = await LocalDatabase.instance.getSession();
    await LocalDatabase.instance.saveSession(token, session?['user_json'] as String? ?? '{}');
  }

  Future<void> removeToken() async {
    await LocalDatabase.instance.clearSession();
  }

  // ----------------------------------------------------------
  // 2. FUNGSI BANTUAN
  // ----------------------------------------------------------

  Uri _url(String path) {
    return Uri.parse('${ApiConfig.baseUrl}$path');
  }

  Future<Map<String, String>> _headers({bool withToken = false}) async {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (withToken) {
      final token = await getToken();

      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;

    try {
      response = await request().timeout(const Duration(seconds: 10));
    } catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server.\n'
        'Pastikan Laravel berjalan di ${ApiConfig.baseUrl}',
        0,
      );
    }

    dynamic data;

    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = 'Terjadi kesalahan (kode ${response.statusCode})';

    if (data is Map && data['message'] == 'Unauthenticated.') {
      message = 'Sesi login habis, silakan login ulang';
    } else if (data is Map && data['errors'] is Map) {
      final errors = data['errors'] as Map;

      message = errors.values.map((e) => (e as List).first).join('\n');
    } else if (data is Map && data['message'] != null) {
      message = data['message'].toString();
    }

    throw ApiException(message, response.statusCode);
  }

  // ----------------------------------------------------------
  // 3. AUTENTIKASI
  // ----------------------------------------------------------

  Future<void> register(String name, String email, String password) async {
    await _send(
      () async => client.post(
        _url('/auth/register'),
        headers: await _headers(),
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      ),
    );
  }

  Future<User> login(String email, String password) async {
    final data = await _send(
      () async => client.post(
        _url('/auth/login'),
        headers: await _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );

    final user = User.fromJson(data['user']);
    await LocalDatabase.instance.saveSession(data['access_token'], jsonEncode(user.toMap()));
    return user;
  }

  Future<User> getMe() async {
    final data = await _send(
      () async => client.get(
        _url('/auth/me'),
        headers: await _headers(withToken: true),
      ),
    );

    final user = User.fromJson(data);
    final session = await LocalDatabase.instance.getSession();
    final token = session?['token'] as String?;
    if (token != null) await LocalDatabase.instance.saveSession(token, jsonEncode(user.toMap()));
    return user;
  }

  Future<void> logout() async {
    try {
      await _send(
        () async => client.post(
          _url('/auth/logout'),
          headers: await _headers(withToken: true),
        ),
      );
    } finally {
      await removeToken();
    }
  }

  // ----------------------------------------------------------
  // 4. CRUD POST
  // ----------------------------------------------------------

  Future<List<Post>> getPosts() async {
    final data = await _send(
      () async => client.get(_url('/posts'), headers: await _headers()),
    );

    return (data as List).map((item) => Post.fromJson(item)).toList();
  }

  Future<Post> getPost(int id) async {
    final data = await _send(
      () async => client.get(_url('/posts/$id'), headers: await _headers()),
    );

    return Post.fromJson(data);
  }

  // ----------------------------------------------------------
  // 5. UPLOAD FILE MULTIPART
  // ----------------------------------------------------------

  Future<http.Response> _sendMultipart(
    String path,
    Map<String, String> fields,
    UploadFile? file,
  ) async {
    final request = http.MultipartRequest('POST', _url(path));

    final headers = await _headers(withToken: true);

    headers.remove('Content-Type');

    request.headers.addAll(headers);
    request.fields.addAll(fields);

    if (file != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', file.bytes, filename: file.name),
      );
    }

    final streamed = await client.send(request);

    return http.Response.fromStream(streamed);
  }

  // ----------------------------------------------------------
  // 6. CREATE POST
  // ----------------------------------------------------------

  Future<Post> createPost(
    String title,
    String content, {
    UploadFile? file,
  }) async {
    final data = await _send(
      () =>
          _sendMultipart('/posts', {'title': title, 'content': content}, file),
    );

    return Post.fromJson(data);
  }

  // ----------------------------------------------------------
  // 7. UPDATE POST
  // ----------------------------------------------------------

  Future<Post> updatePost(
    int id,
    String title,
    String content, {
    UploadFile? file,
    bool removeFile = false,
  }) async {
    final data = await _send(
      () => _sendMultipart('/posts/$id', {
        '_method': 'PATCH',
        'title': title,
        'content': content,
        if (removeFile) 'remove_file': '1',
      }, file),
    );

    return Post.fromJson(data);
  }

  // ----------------------------------------------------------
  // 8. DELETE POST
  // ----------------------------------------------------------

  Future<void> deletePost(int id) async {
    await _send(
      () async => client.delete(
        _url('/posts/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }
}
