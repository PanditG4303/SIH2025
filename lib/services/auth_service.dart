import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const Duration _timeout = Duration(seconds: 30);
  
  static String get baseUrl => dotenv.env['BACKEND_BASE_URL'] ?? 'http://127.0.0.1:8000';

  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        throw Exception('Invalid response format');
      }
      throw Exception('Login failed: ${res.statusCode} - ${res.body}');
    } catch (e) {
      debugPrint('Login error: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> register(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        throw Exception('Invalid response format');
      }
      throw Exception('Registration failed: ${res.statusCode} - ${res.body}');
    } catch (e) {
      debugPrint('Registration error: $e');
      rethrow;
    }
  }
}
