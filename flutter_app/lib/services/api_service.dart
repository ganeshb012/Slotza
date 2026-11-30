import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static String _baseUrl = AppConfig.initialApiBaseUrl;
  static String? _token;

  static String get baseUrl => _baseUrl;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('slotza_api_url');
    _baseUrl = AppConfig.initialApiBaseUrl;
    _token = prefs.getString('slotza_token');
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) {
      await prefs.remove('slotza_api_url');
      _baseUrl = AppConfig.initialApiBaseUrl;
    } else {
      await prefs.setString('slotza_api_url', cleaned);
      _baseUrl = cleaned;
    }
  }

  static Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove('slotza_token');
    } else {
      await prefs.setString('slotza_token', token);
    }
  }

  static Map<String, String> _headers({bool jsonBody = true}) {
    final headers = <String, String>{};
    if (jsonBody) headers['Content-Type'] = 'application/json';
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  static dynamic _parseResponse(http.Response res) {
    final text = res.body;
    dynamic data;
    try {
      data = text.isNotEmpty ? jsonDecode(text) : null;
    } catch (_) {
      data = {'detail': text};
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = (data is Map && data['detail'] != null)
          ? data['detail'].toString()
          : 'Request failed (${res.statusCode})';
      throw ApiException(msg, statusCode: res.statusCode);
    }
    return data;
  }

  static Future<dynamic> get(String path) async {
    return _sendWithFallback((base) => http
        .get(Uri.parse('$base$path'), headers: _headers(jsonBody: false))
        .timeout(const Duration(seconds: 6)));
  }

  static Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    return _sendWithFallback((base) => http
        .post(
          Uri.parse('$base$path'),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 6)));
  }

  static Future<dynamic> put(String path, {Map<String, dynamic>? body}) async {
    return _sendWithFallback((base) => http
        .put(
          Uri.parse('$base$path'),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 6)));
  }

  static Future<dynamic> patch(String path, {Map<String, dynamic>? body}) async {
    return _sendWithFallback((base) => http
        .patch(
          Uri.parse('$base$path'),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 6)));
  }

  static Future<dynamic> delete(String path) async {
    return _sendWithFallback((base) => http
        .delete(Uri.parse('$base$path'), headers: _headers(jsonBody: false))
        .timeout(const Duration(seconds: 6)));
  }

  static Future<dynamic> _sendWithFallback(
      Future<http.Response> Function(String base) requestFn) async {
    final candidates = <String>[
      _baseUrl,
      if (_baseUrl != 'http://127.0.0.1:8000') 'http://127.0.0.1:8000',
    ];
    Object? lastErr;
    for (final base in candidates) {
      try {
        final res = await requestFn(base);
        _baseUrl = base;
        return _parseResponse(res);
      } catch (e) {
        if (e is ApiException) rethrow;
        lastErr = e;
      }
    }
    throw ApiException(
      'Cannot reach Slotza backend (${lastErr ?? "connection failed"}). Make sure uvicorn is running on port 8000.',
    );
  }

  static Future<String> uploadPhoto(String filePath) async {
    final req = http.MultipartRequest('POST', Uri.parse('$_baseUrl/api/owners/upload-photo'));
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    req.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final res = await http.Response.fromStream(streamed);
    final data = _parseResponse(res) as Map<String, dynamic>;
    return (data['image_url'] ?? '') as String;
  }

  static Future<String> uploadPhotoBytes(List<int> bytes, {String filename = 'parking.jpg'}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$_baseUrl/api/owners/upload-photo'));
    if (_token != null && _token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_token';
    }
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final res = await http.Response.fromStream(streamed);
    final data = _parseResponse(res) as Map<String, dynamic>;
    return (data['image_url'] ?? '') as String;
  }
}
