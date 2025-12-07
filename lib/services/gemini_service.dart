/// Gemini AI Service for Note Generation
/// Uses Google's Gemini API for AI-powered note generation
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';

/// Result wrapper for Gemini API responses
class GeminiResult {
  final bool success;
  final String? content;
  final String? error;

  const GeminiResult._({
    required this.success,
    this.content,
    this.error,
  });

  factory GeminiResult.success(String content) => GeminiResult._(
        success: true,
        content: content,
      );

  factory GeminiResult.failure(String error) => GeminiResult._(
        success: false,
        error: error,
      );
}

/// Gemini AI Service for generating notes and educational content
class GeminiService {
  GeminiService._();

  static const Duration _timeout = Duration(seconds: 90);

  /// Generate notes using Gemini AI
  static Future<GeminiResult> generateNotes({
    required String subject,
    required String topic,
    String? board,
    String? classLevel,
    String? additionalDetails,
    String language = 'English',
    double detailLevel = 0.5, // 0.0 = brief, 1.0 = very detailed
  }) async {
    try {
      final prompt = _buildNotesPrompt(
        subject: subject,
        topic: topic,
        board: board,
        classLevel: classLevel,
        additionalDetails: additionalDetails,
        language: language,
        detailLevel: detailLevel,
      );

      return await _callGeminiApi(prompt);
    } catch (e) {
      debugPrint('Gemini generateNotes error: $e');
      return GeminiResult.failure('Failed to generate notes: $e');
    }
  }

  /// Summarize text using Gemini AI
  static Future<GeminiResult> summarizeText({
    required String text,
    String language = 'English',
    int maxLength = 500,
  }) async {
    try {
      final prompt = '''
You are an expert at summarizing educational content. 
Summarize the following text in $language.
Keep the summary concise but comprehensive, around $maxLength words maximum.
Maintain the key points and important details.

Text to summarize:
$text

Provide a clear, well-structured summary:
''';

      return await _callGeminiApi(prompt);
    } catch (e) {
      debugPrint('Gemini summarizeText error: $e');
      return GeminiResult.failure('Failed to summarize text: $e');
    }
  }

  /// Explain a concept using Gemini AI
  static Future<GeminiResult> explainConcept({
    required String concept,
    required String subject,
    String? classLevel,
    String language = 'English',
  }) async {
    try {
      final levelContext =
          classLevel != null ? 'for a $classLevel student' : 'in simple terms';

      final prompt = '''
You are an expert $subject teacher. Explain the following concept $levelContext in $language.

Concept: $concept

Provide a clear explanation with:
1. Definition
2. Key points
3. Examples (if applicable)
4. Real-world applications (if applicable)

Make the explanation engaging and easy to understand:
''';

      return await _callGeminiApi(prompt);
    } catch (e) {
      debugPrint('Gemini explainConcept error: $e');
      return GeminiResult.failure('Failed to explain concept: $e');
    }
  }

  /// Generate quiz questions using Gemini AI
  static Future<GeminiResult> generateQuiz({
    required String topic,
    required String subject,
    int questionCount = 5,
    String difficulty = 'medium', // easy, medium, hard
    String language = 'English',
  }) async {
    try {
      final prompt = '''
You are an expert quiz creator for educational content.
Create $questionCount $difficulty difficulty questions about "$topic" in $subject.
Generate the quiz in $language.

For each question provide:
1. The question
2. Four options (A, B, C, D)
3. The correct answer
4. A brief explanation

Format the output as:
Q1: [Question]
A) [Option A]
B) [Option B]
C) [Option C]
D) [Option D]
Answer: [Correct letter]
Explanation: [Brief explanation]

Generate the quiz:
''';

      return await _callGeminiApi(prompt);
    } catch (e) {
      debugPrint('Gemini generateQuiz error: $e');
      return GeminiResult.failure('Failed to generate quiz: $e');
    }
  }

  /// Solve a math problem using Gemini AI
  static Future<GeminiResult> solveMathProblem({
    required String problem,
    bool showSteps = true,
    String language = 'English',
  }) async {
    try {
      final stepsInstruction = showSteps
          ? 'Show all steps clearly with explanations for each step.'
          : 'Provide the final answer directly.';

      final prompt = '''
You are an expert mathematics tutor.
Solve the following math problem in $language.
$stepsInstruction

Problem: $problem

Solution:
''';

      return await _callGeminiApi(prompt);
    } catch (e) {
      debugPrint('Gemini solveMathProblem error: $e');
      return GeminiResult.failure('Failed to solve problem: $e');
    }
  }

  /// Build the notes generation prompt
  static String _buildNotesPrompt({
    required String subject,
    required String topic,
    String? board,
    String? classLevel,
    String? additionalDetails,
    required String language,
    required double detailLevel,
  }) {
    final detailDescription = detailLevel < 0.3
        ? 'brief and concise'
        : detailLevel < 0.7
            ? 'moderately detailed'
            : 'comprehensive and detailed';

    final boardContext = board != null && board.isNotEmpty
        ? 'following the $board curriculum'
        : '';

    final classContext = classLevel != null && classLevel.isNotEmpty
        ? 'for $classLevel level'
        : '';

    final additionalContext =
        additionalDetails != null && additionalDetails.isNotEmpty
            ? '\n\nAdditional requirements: $additionalDetails'
            : '';

    return '''
You are an expert educational content creator and teacher.
Create $detailDescription study notes on the topic "$topic" in $subject $boardContext $classContext.
Write the notes in $language.
$additionalContext

Structure the notes with:
1. **Introduction** - Brief overview of the topic
2. **Key Concepts** - Main ideas and definitions
3. **Detailed Explanation** - In-depth coverage of the topic
4. **Important Points** - Bullet points of key takeaways
5. **Examples** - Practical examples where applicable
6. **Summary** - Quick revision points

Use proper formatting with headings, bullet points, and numbered lists.
Make the content engaging, accurate, and suitable for studying.

Generate the notes:
''';
  }

  /// Call the Gemini API
  static Future<GeminiResult> _callGeminiApi(String prompt) async {
    final url = Uri.parse(
      '${AppConstants.geminiBaseUrl}/models/${AppConstants.geminiModel}:generateContent?key=${AppConstants.geminiApiKey}',
    );

    final requestBody = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.7,
        'topK': 40,
        'topP': 0.95,
        'maxOutputTokens': 8192,
      },
      'safetySettings': [
        {
          'category': 'HARM_CATEGORY_HARASSMENT',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
        },
        {
          'category': 'HARM_CATEGORY_HATE_SPEECH',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
        },
        {
          'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
        },
        {
          'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
          'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
        },
      ],
    };

    try {
      debugPrint('Calling Gemini API...');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(_timeout);

      debugPrint('Gemini API response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        // Extract the generated text from the response
        final candidates = data['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          final firstCandidate = candidates[0] as Map<String, dynamic>;
          final content = firstCandidate['content'] as Map<String, dynamic>?;

          if (content != null) {
            final parts = content['parts'] as List<dynamic>?;
            if (parts != null && parts.isNotEmpty) {
              final text = parts[0]['text'] as String?;
              if (text != null && text.isNotEmpty) {
                return GeminiResult.success(text);
              }
            }
          }
        }

        // Check for blocked content
        final promptFeedback = data['promptFeedback'] as Map<String, dynamic>?;
        if (promptFeedback != null) {
          final blockReason = promptFeedback['blockReason'] as String?;
          if (blockReason != null) {
            return GeminiResult.failure('Content blocked: $blockReason');
          }
        }

        return GeminiResult.failure('No content generated');
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body) as Map<String, dynamic>;
        final error = errorData['error'] as Map<String, dynamic>?;
        final message = error?['message'] as String? ?? 'Bad request';
        return GeminiResult.failure('API Error: $message');
      } else if (response.statusCode == 403) {
        return GeminiResult.failure('API key invalid or quota exceeded');
      } else if (response.statusCode == 429) {
        return GeminiResult.failure(
            'Rate limit exceeded. Please try again later.');
      } else {
        return GeminiResult.failure('API Error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Gemini API call error: $e');
      if (e.toString().contains('TimeoutException')) {
        return GeminiResult.failure('Request timed out. Please try again.');
      }
      return GeminiResult.failure('Network error: $e');
    }
  }

  /// Check if the API key is configured
  static bool get isConfigured =>
      AppConstants.geminiApiKey.isNotEmpty &&
      AppConstants.geminiApiKey != 'YOUR_API_KEY_HERE';

  /// Test the API connection
  static Future<bool> testConnection() async {
    try {
      final result = await _callGeminiApi('Say "Hello" in one word.');
      return result.success;
    } catch (e) {
      debugPrint('Gemini connection test failed: $e');
      return false;
    }
  }
}
