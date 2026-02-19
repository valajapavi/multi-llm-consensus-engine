import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:8000';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  static Future<void> setToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  static Future<void> clearToken() async {
    await _storage.delete(key: 'auth_token');
  }

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ─── AUTH ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> signup(String email, String username, String password) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/auth/signup'),
      headers: await _headers(auth: false),
      body: jsonEncode({'email': email, 'username': username, 'password': password}),
    );
    return jsonDecode(resp.body);
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': email, 'password': password},
    );
    return jsonDecode(resp.body);
  }

  static Future<void> logout() async {
    await clearToken();
  }

  // ─── USER ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getMe() async {
    final resp = await http.get(
      Uri.parse('$baseUrl/api/users/me'),
      headers: await _headers(),
    );
    return jsonDecode(resp.body);
  }

  static Future<Map<String, dynamic>> updateMe(Map<String, dynamic> data) async {
    final resp = await http.put(
      Uri.parse('$baseUrl/api/users/me'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    return jsonDecode(resp.body);
  }

  static Future<Map<String, dynamic>> changePassword(String oldPass, String newPass) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/users/me/change-password'),
      headers: await _headers(),
      body: jsonEncode({'old_password': oldPass, 'new_password': newPass}),
    );
    return jsonDecode(resp.body);
  }

  // ─── CHAT ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> sendMessage(
    String prompt, {
    int? sessionId,
    bool useRag = false,
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/chat/send'),
      headers: await _headers(),
      body: jsonEncode({
        'prompt': prompt,
        if (sessionId != null) 'session_id': sessionId,
        'use_rag': useRag,
      }),
    );
    return jsonDecode(resp.body);
  }

  static Future<Map<String, dynamic>> getMessages(int sessionId) async {
    final resp = await http.get(
      Uri.parse('$baseUrl/api/chat/sessions/$sessionId/messages'),
      headers: await _headers(),
    );
    return jsonDecode(resp.body);
  }

  // ─── HISTORY ─────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getHistory({bool archived = false}) async {
    final resp = await http.get(
      Uri.parse('$baseUrl/api/history?archived=$archived'),
      headers: await _headers(),
    );
    return jsonDecode(resp.body);
  }

  static Future<void> archiveSession(int sessionId) async {
    await http.patch(
      Uri.parse('$baseUrl/api/history/$sessionId/archive'),
      headers: await _headers(),
    );
  }

  static Future<void> deleteSession(int sessionId) async {
    await http.delete(
      Uri.parse('$baseUrl/api/history/$sessionId'),
      headers: await _headers(),
    );
  }

  // ─── FILES ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> uploadFile(File file) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/files/upload'));
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await request.send();
    final resp = await http.Response.fromStream(streamed);
    return jsonDecode(resp.body);
  }

  static Future<List<dynamic>> getFiles() async {
    final resp = await http.get(
      Uri.parse('$baseUrl/api/files'),
      headers: await _headers(),
    );
    return jsonDecode(resp.body);
  }

  static Future<void> deleteFile(int fileId) async {
    await http.delete(
      Uri.parse('$baseUrl/api/files/$fileId'),
      headers: await _headers(),
    );
  }

  // ─── VOICE ───────────────────────────────────────────────────────────────
  static Future<String> transcribeAudio(File audioFile) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/voice/transcribe'));
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('audio', audioFile.path));
    final streamed = await request.send();
    final resp = await http.Response.fromStream(streamed);
    final data = jsonDecode(resp.body);
    return data['text'] ?? '';
  }
}
