import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import 'gemini_service.dart';

/// AI Provider enum for selecting which AI to use
enum AiProvider { gemini, backend, auto }

class NotesApiService {
  static const Duration _timeout =
      Duration(seconds: 60); // Longer timeout for AI generation

  // Use environment variable or fallback to local IP
  static String get baseUrl =>
      dotenv.env['NOTES_API_BASE_URL'] ??
      dotenv.env['BACKEND_URL'] ??
      'http://192.168.3.115:8000';

  /// Generate notes using AI (auto-selects best available provider)
  /// Priority: Gemini -> Backend
  static Future<Map<String, dynamic>> generateNote(Map<String, dynamic> payload,
      {AiProvider provider = AiProvider.auto}) async {
    // If specific provider requested, use that
    if (provider == AiProvider.gemini) {
      return await generateNoteWithGemini(payload);
    }
    if (provider == AiProvider.backend) {
      return await _generateNoteFromBackend(payload);
    }

    // Auto mode: Try Gemini first, then backend

    // Try Gemini AI first if configured
    if (GeminiService.isConfigured) {
      try {
        final geminiResult = await GeminiService.generateNotes(
          subject: payload['subject']?.toString() ?? '',
          topic: payload['topic']?.toString() ?? '',
          board: payload['board']?.toString(),
          classLevel: payload['class']?.toString(),
          additionalDetails: payload['details']?.toString(),
          language: payload['language']?.toString() ?? 'English',
          detailLevel: (payload['detailedness'] as num?)?.toDouble() ?? 0.5,
        );

        if (geminiResult.success && geminiResult.content != null) {
          debugPrint('Notes generated successfully using Gemini AI');
          return {
            'note': geminiResult.content,
            'source': 'gemini',
            'success': true,
          };
        }

        debugPrint(
            'Gemini failed, falling back to backend: ${geminiResult.error}');
      } catch (e) {
        debugPrint('Gemini error, falling back to backend: $e');
      }
    }

    // Fallback to backend API
    return await _generateNoteFromBackend(payload);
  }

  /// Generate notes using the backend API
  static Future<Map<String, dynamic>> _generateNoteFromBackend(
      Map<String, dynamic> payload) async {
    final url = Uri.parse('$baseUrl/generate-note');

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          decoded['source'] = 'backend';
          return decoded;
        }
        throw Exception('Invalid response format');
      } else {
        throw Exception(
            'Failed to generate note: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('Generate note error: $e');
      rethrow;
    }
  }

  /// Generate notes using only Gemini AI
  static Future<Map<String, dynamic>> generateNoteWithGemini(
      Map<String, dynamic> payload) async {
    final result = await GeminiService.generateNotes(
      subject: payload['subject']?.toString() ?? '',
      topic: payload['topic']?.toString() ?? '',
      board: payload['board']?.toString(),
      classLevel: payload['class']?.toString(),
      additionalDetails: payload['details']?.toString(),
      language: payload['language']?.toString() ?? 'English',
      detailLevel: (payload['detailedness'] as num?)?.toDouble() ?? 0.5,
    );

    if (result.success && result.content != null) {
      return {
        'note': result.content,
        'source': 'gemini',
        'success': true,
      };
    }

    throw Exception(result.error ?? 'Failed to generate notes with Gemini');
  }

  /// Get list of available AI providers
  static List<AiProvider> getAvailableProviders() {
    final providers = <AiProvider>[];

    if (GeminiService.isConfigured) {
      providers.add(AiProvider.gemini);
    }
    providers.add(AiProvider.backend);

    return providers;
  }

  /// Check if any AI provider is available
  static bool get hasAiProvider => GeminiService.isConfigured;
}
