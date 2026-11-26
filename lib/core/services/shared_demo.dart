import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SharedDemo {
  static const enabled = bool.fromEnvironment('ACADMIX_SHARED_DEMO');
  static final _key = (kIsWeb && enabled) ? (Uri.base.queryParameters['demo_key'] ?? '') : '';
  static String? role;
  static Map<String, dynamic>? profile;

  static Future<dynamic> request(String operation, [Map<String, dynamic>? body]) async {
    if (!kIsWeb || !enabled) return null;
    final url = Uri.base.resolve('/demo-api/$operation');
    final headers = {'Authorization': 'Bearer $_key', 'Content-Type': 'application/json'};
    final response = await (body == null
            ? http.get(url, headers: headers)
            : http.post(url, headers: headers, body: jsonEncode(body)))
        .timeout(const Duration(seconds: 12));
    final result = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode != 200) {
      throw StateError(result['error']?.toString() ?? 'Demo connection failed');
    }
    return result;
  }

  static Future<void> initialize() async {
    if (!kIsWeb || !enabled) return;
    try {
      final session = await request('session');
      if (session is Map && session['role'] is String) {
        role = session['role'] as String;
        if (role == 'Student') {
          final p = await request('profile');
          if (p is Map<String, dynamic>) {
            profile = p;
          }
        }
      }
    } catch (_) {}
  }
}
