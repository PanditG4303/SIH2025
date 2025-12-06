import 'dart:convert';
import 'package:http/http.dart' as http;

class NotesApiService {
  // Use your PC's local IP address here
  static const String baseUrl = 'http://192.168.3.115:8000';

  static Future<Map<String, dynamic>> generateNote(Map<String, dynamic> payload) async {
    final url = Uri.parse('$baseUrl/generate-note');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to generate note: ${response.statusCode}');
    }
  }
}


