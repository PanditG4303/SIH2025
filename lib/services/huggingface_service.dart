import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/app_constants.dart';
import '../core/services/logger_service.dart';

/// Hugging Face AI Service for free AI-powered features
/// Uses Hugging Face Inference API with open-source models
class HuggingFaceService {
  static final HuggingFaceService _instance = HuggingFaceService._internal();
  factory HuggingFaceService() => _instance;
  HuggingFaceService._internal();

  final String _apiKey = AppConstants.huggingFaceApiKey;
  final String _baseUrl = AppConstants.huggingFaceBaseUrl;
  final String _textModel = AppConstants.huggingFaceTextModel;
  final String _summaryModel = AppConstants.huggingFaceSummaryModel;

  bool _isInitialized = false;

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Verify API key is valid with a simple request
      final response = await http.get(
        Uri.parse('https://huggingface.co/api/whoami'),
        headers: {'Authorization': 'Bearer $_apiKey'},
      );

      if (response.statusCode == 200) {
        _isInitialized = true;
        LoggerService.info('HuggingFaceService initialized successfully');
      } else {
        LoggerService.warning(
            'HuggingFace API key may be invalid: ${response.statusCode}');
        _isInitialized = true; // Still allow usage, may work for some models
      }
    } catch (e) {
      LoggerService.error('Failed to initialize HuggingFaceService: $e');
      _isInitialized = true; // Allow usage anyway
    }
  }

  /// Generate notes from a topic using Mistral model
  Future<String> generateNotes({
    required String topic,
    String? context,
    String language = 'English',
  }) async {
    final prompt =
        '''<s>[INST] You are an expert educational content creator. Generate comprehensive, well-structured study notes on the following topic.

Topic: $topic
${context != null ? 'Additional Context: $context' : ''}
Language: $language

Requirements:
1. Create clear, organized notes with headings and bullet points
2. Include key concepts, definitions, and examples
3. Add important facts and figures where relevant
4. Structure content for easy learning and revision
5. Use simple, clear language appropriate for students

Generate the study notes now: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// Summarize text using BART model
  Future<String> summarizeText({
    required String text,
    int maxLength = 250,
    int minLength = 50,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/$_summaryModel'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inputs': text,
          'parameters': {
            'max_length': maxLength,
            'min_length': minLength,
            'do_sample': false,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List && data.isNotEmpty) {
          return data[0]['summary_text'] ?? 'Failed to generate summary';
        }
        return data['summary_text'] ?? 'Failed to generate summary';
      } else if (response.statusCode == 503) {
        // Model is loading, wait and retry
        LoggerService.info('Summary model is loading, waiting...');
        await Future.delayed(const Duration(seconds: 20));
        return await summarizeText(
            text: text, maxLength: maxLength, minLength: minLength);
      } else {
        LoggerService.error('Summarization failed: ${response.body}');
        // Fallback to text generation model
        return await _generateText(
          '<s>[INST] Summarize the following text in a concise manner:\n\n$text [/INST]',
          model: _textModel,
        );
      }
    } catch (e) {
      LoggerService.error('Error in summarizeText: $e');
      rethrow;
    }
  }

  /// Explain a concept in simple terms
  Future<String> explainConcept({
    required String concept,
    String level = 'high school',
    String language = 'English',
  }) async {
    final prompt =
        '''<s>[INST] You are a friendly and patient teacher. Explain the following concept in simple terms suitable for a $level student.

Concept: $concept
Language: $language

Requirements:
1. Start with a simple definition
2. Use relatable examples and analogies
3. Break down complex ideas into smaller parts
4. Include real-world applications
5. End with key takeaways

Explain now: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// Generate quiz questions from content
  Future<String> generateQuiz({
    required String content,
    int numberOfQuestions = 5,
    String difficulty = 'medium',
  }) async {
    final prompt = '''<s>[INST] Create a quiz based on the following content.

Content: $content

Requirements:
1. Generate exactly $numberOfQuestions questions
2. Difficulty level: $difficulty
3. Include a mix of multiple choice, true/false, and short answer questions
4. Provide correct answers for each question
5. Format clearly with question numbers

Generate the quiz: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// Solve math problems
  Future<String> solveMathProblem({
    required String problem,
    bool showSteps = true,
  }) async {
    final prompt =
        '''<s>[INST] You are an expert mathematics tutor. Solve the following math problem${showSteps ? ' with detailed step-by-step explanation' : ''}.

Problem: $problem

Requirements:
1. Show clear mathematical reasoning
2. ${showSteps ? 'Explain each step clearly' : 'Provide the final answer'}
3. Use proper mathematical notation
4. Verify the answer if possible

Solve: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// Answer questions about content
  Future<String> answerQuestion({
    required String question,
    required String context,
  }) async {
    final prompt =
        '''<s>[INST] Based on the following context, answer the question accurately.

Context: $context

Question: $question

Provide a clear, accurate answer based on the given context: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// Generate flashcards from content
  Future<String> generateFlashcards({
    required String content,
    int numberOfCards = 10,
  }) async {
    final prompt =
        '''<s>[INST] Create educational flashcards from the following content.

Content: $content

Requirements:
1. Generate $numberOfCards flashcards
2. Each card should have a clear question on front
3. Concise, accurate answer on back
4. Focus on key concepts and important facts
5. Format: 
   Card 1:
   Front: [Question]
   Back: [Answer]

Generate flashcards: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// Create study plan
  Future<String> createStudyPlan({
    required String subjects,
    required String duration,
    String? goals,
  }) async {
    final prompt = '''<s>[INST] Create a comprehensive study plan.

Subjects: $subjects
Duration: $duration
${goals != null ? 'Goals: $goals' : ''}

Requirements:
1. Break down into daily/weekly schedules
2. Allocate time based on subject difficulty
3. Include revision periods
4. Add break times for better retention
5. Provide study tips for each subject

Create the study plan: [/INST]''';

    return await _generateText(prompt, model: _textModel);
  }

  /// General text generation using Mistral
  Future<String> _generateText(String prompt, {String? model}) async {
    final targetModel = model ?? _textModel;

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/$targetModel'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inputs': prompt,
          'parameters': {
            'max_new_tokens': 2048,
            'temperature': 0.7,
            'top_p': 0.95,
            'do_sample': true,
            'return_full_text': false,
          },
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List && data.isNotEmpty) {
          return _cleanResponse(data[0]['generated_text'] ?? '');
        }
        return _cleanResponse(data['generated_text'] ?? '');
      } else if (response.statusCode == 503) {
        // Model is loading
        final error = jsonDecode(response.body);
        final estimatedTime = error['estimated_time'] ?? 20;
        LoggerService.info('Model is loading, waiting ${estimatedTime}s...');
        await Future.delayed(Duration(seconds: (estimatedTime as num).toInt()));
        return await _generateText(prompt, model: model);
      } else if (response.statusCode == 429) {
        throw Exception('Rate limit exceeded. Please try again later.');
      } else {
        LoggerService.error(
            'HuggingFace API error: ${response.statusCode} - ${response.body}');
        throw Exception('Failed to generate text: ${response.statusCode}');
      }
    } catch (e) {
      LoggerService.error('Error in _generateText: $e');
      rethrow;
    }
  }

  /// Clean the response text
  String _cleanResponse(String text) {
    // Remove any remaining instruction tags
    text = text.replaceAll(RegExp(r'\[INST\].*?\[/INST\]', dotAll: true), '');
    text = text.replaceAll(RegExp(r'<s>|</s>'), '');
    return text.trim();
  }

  /// Check if the service is available
  Future<bool> isAvailable() async {
    try {
      final response = await http.get(
        Uri.parse('https://huggingface.co/api/whoami'),
        headers: {'Authorization': 'Bearer $_apiKey'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get service status
  bool get isInitialized => _isInitialized;
}
