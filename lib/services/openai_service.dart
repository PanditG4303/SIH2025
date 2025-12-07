/// OpenAI Service for Note Generation
/// Uses OpenAI's GPT API for AI-powered note generation
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';

/// Result wrapper for OpenAI API responses
class OpenAiResult {
  final bool success;
  final String? content;
  final String? error;
  final int? tokensUsed;

  const OpenAiResult._({
    required this.success,
    this.content,
    this.error,
    this.tokensUsed,
  });

  factory OpenAiResult.success(String content, {int? tokensUsed}) =>
      OpenAiResult._(
        success: true,
        content: content,
        tokensUsed: tokensUsed,
      );

  factory OpenAiResult.failure(String error) => OpenAiResult._(
        success: false,
        error: error,
      );
}

/// OpenAI Service for generating notes and educational content
class OpenAiService {
  OpenAiService._();

  static const Duration _timeout = Duration(seconds: 120);

  /// Generate notes using OpenAI GPT
  static Future<OpenAiResult> generateNotes({
    required String subject,
    required String topic,
    String? board,
    String? classLevel,
    String? additionalDetails,
    String language = 'English',
    double detailLevel = 0.5, // 0.0 = brief, 1.0 = very detailed
  }) async {
    try {
      final systemPrompt = '''
You are an expert educational content creator and teacher. 
You create high-quality, well-structured study notes that are easy to understand and remember.
Always use proper formatting with headings, bullet points, and numbered lists.
Make the content engaging, accurate, and suitable for studying.
''';

      final userPrompt = _buildNotesPrompt(
        subject: subject,
        topic: topic,
        board: board,
        classLevel: classLevel,
        additionalDetails: additionalDetails,
        language: language,
        detailLevel: detailLevel,
      );

      return await _callOpenAiApi(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        temperature: 0.7,
      );
    } catch (e) {
      debugPrint('OpenAI generateNotes error: $e');
      return OpenAiResult.failure('Failed to generate notes: $e');
    }
  }

  /// Summarize text using OpenAI GPT
  static Future<OpenAiResult> summarizeText({
    required String text,
    String language = 'English',
    int maxLength = 500,
  }) async {
    try {
      const systemPrompt =
          'You are an expert at summarizing educational content concisely while maintaining key information.';

      final userPrompt = '''
Summarize the following text in $language.
Keep the summary concise but comprehensive, around $maxLength words maximum.
Maintain the key points and important details.

Text to summarize:
$text

Provide a clear, well-structured summary:
''';

      return await _callOpenAiApi(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        temperature: 0.5,
      );
    } catch (e) {
      debugPrint('OpenAI summarizeText error: $e');
      return OpenAiResult.failure('Failed to summarize text: $e');
    }
  }

  /// Explain a concept using OpenAI GPT
  static Future<OpenAiResult> explainConcept({
    required String concept,
    required String subject,
    String? classLevel,
    String language = 'English',
  }) async {
    try {
      final levelContext =
          classLevel != null ? 'for a $classLevel student' : 'in simple terms';

      final systemPrompt =
          'You are an expert $subject teacher who excels at explaining complex concepts clearly.';

      final userPrompt = '''
Explain the following concept $levelContext in $language.

Concept: $concept

Provide a clear explanation with:
1. Definition
2. Key points
3. Examples (if applicable)
4. Real-world applications (if applicable)

Make the explanation engaging and easy to understand:
''';

      return await _callOpenAiApi(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        temperature: 0.7,
      );
    } catch (e) {
      debugPrint('OpenAI explainConcept error: $e');
      return OpenAiResult.failure('Failed to explain concept: $e');
    }
  }

  /// Generate quiz questions using OpenAI GPT
  static Future<OpenAiResult> generateQuiz({
    required String topic,
    required String subject,
    int questionCount = 5,
    String difficulty = 'medium', // easy, medium, hard
    String language = 'English',
  }) async {
    try {
      const systemPrompt =
          'You are an expert quiz creator for educational content. Create well-balanced, educational quiz questions.';

      final userPrompt = '''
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

      return await _callOpenAiApi(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        temperature: 0.8,
      );
    } catch (e) {
      debugPrint('OpenAI generateQuiz error: $e');
      return OpenAiResult.failure('Failed to generate quiz: $e');
    }
  }

  /// Solve a math problem using OpenAI GPT
  static Future<OpenAiResult> solveMathProblem({
    required String problem,
    bool showSteps = true,
    String language = 'English',
  }) async {
    try {
      const systemPrompt =
          'You are an expert mathematics tutor. Solve problems step-by-step with clear explanations.';

      final stepsInstruction = showSteps
          ? 'Show all steps clearly with explanations for each step.'
          : 'Provide the final answer directly.';

      final userPrompt = '''
Solve the following math problem in $language.
$stepsInstruction

Problem: $problem

Solution:
''';

      return await _callOpenAiApi(
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        temperature: 0.3,
      );
    } catch (e) {
      debugPrint('OpenAI solveMathProblem error: $e');
      return OpenAiResult.failure('Failed to solve problem: $e');
    }
  }

  /// Chat with AI assistant
  static Future<OpenAiResult> chat({
    required String message,
    List<Map<String, String>>? conversationHistory,
    String? systemContext,
  }) async {
    try {
      final systemPrompt = systemContext ??
          'You are a helpful educational assistant. Help students with their studies and answer questions clearly.';

      return await _callOpenAiApi(
        systemPrompt: systemPrompt,
        userPrompt: message,
        conversationHistory: conversationHistory,
        temperature: 0.7,
      );
    } catch (e) {
      debugPrint('OpenAI chat error: $e');
      return OpenAiResult.failure('Failed to get response: $e');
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

Generate the notes:
''';
  }

  /// Call the OpenAI API
  static Future<OpenAiResult> _callOpenAiApi({
    required String systemPrompt,
    required String userPrompt,
    List<Map<String, String>>? conversationHistory,
    double temperature = 0.7,
    int maxTokens = 4096,
  }) async {
    final url = Uri.parse('${AppConstants.openAiBaseUrl}/chat/completions');

    // Build messages array
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
    ];

    // Add conversation history if provided
    if (conversationHistory != null) {
      messages.addAll(conversationHistory);
    }

    // Add current user message
    messages.add({'role': 'user', 'content': userPrompt});

    final requestBody = {
      'model': AppConstants.openAiModel,
      'messages': messages,
      'temperature': temperature,
      'max_tokens': maxTokens,
    };

    try {
      debugPrint('Calling OpenAI API...');

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${AppConstants.openAiApiKey}',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(_timeout);

      debugPrint('OpenAI API response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        // Extract the generated text from the response
        final choices = data['choices'] as List<dynamic>?;
        if (choices != null && choices.isNotEmpty) {
          final firstChoice = choices[0] as Map<String, dynamic>;
          final message = firstChoice['message'] as Map<String, dynamic>?;

          if (message != null) {
            final content = message['content'] as String?;
            if (content != null && content.isNotEmpty) {
              // Get token usage
              final usage = data['usage'] as Map<String, dynamic>?;
              final totalTokens = usage?['total_tokens'] as int?;

              return OpenAiResult.success(content, tokensUsed: totalTokens);
            }
          }
        }

        return OpenAiResult.failure('No content generated');
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body) as Map<String, dynamic>;
        final error = errorData['error'] as Map<String, dynamic>?;
        final message = error?['message'] as String? ?? 'Bad request';
        return OpenAiResult.failure('API Error: $message');
      } else if (response.statusCode == 401) {
        return OpenAiResult.failure('Invalid API key');
      } else if (response.statusCode == 429) {
        return OpenAiResult.failure(
            'Rate limit exceeded or quota reached. Please try again later.');
      } else if (response.statusCode == 500) {
        return OpenAiResult.failure('OpenAI server error. Please try again.');
      } else {
        return OpenAiResult.failure('API Error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('OpenAI API call error: $e');
      if (e.toString().contains('TimeoutException')) {
        return OpenAiResult.failure('Request timed out. Please try again.');
      }
      return OpenAiResult.failure('Network error: $e');
    }
  }

  /// Check if the API key is configured
  static bool get isConfigured =>
      AppConstants.openAiApiKey.isNotEmpty &&
      AppConstants.openAiApiKey != 'YOUR_API_KEY_HERE' &&
      AppConstants.openAiApiKey.startsWith('sk-');

  /// Test the API connection
  static Future<bool> testConnection() async {
    try {
      final result = await _callOpenAiApi(
        systemPrompt: 'You are a helpful assistant.',
        userPrompt: 'Say "Hello" in one word.',
        maxTokens: 10,
      );
      return result.success;
    } catch (e) {
      debugPrint('OpenAI connection test failed: $e');
      return false;
    }
  }

  /// Get available models (for future use)
  static Future<List<String>> getAvailableModels() async {
    try {
      final url = Uri.parse('${AppConstants.openAiBaseUrl}/models');

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer ${AppConstants.openAiApiKey}',
        },
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final models = data['data'] as List<dynamic>?;

        if (models != null) {
          return models
              .map((m) => (m as Map<String, dynamic>)['id'] as String)
              .where((id) => id.startsWith('gpt'))
              .toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('Failed to get OpenAI models: $e');
      return [];
    }
  }
}
