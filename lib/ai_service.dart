import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

/// The key is passed in at run time and is never stored in source code:
///   flutter run --dart-define=AI_API_KEY=your_key_here
const _envApiKey = String.fromEnvironment('AI_API_KEY');

/// Talks to the Google Gemini Interactions API.
/// Docs: https://ai.google.dev/gemini-api/docs/text-generation
class AiService {
  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/interactions';
  static const _model = 'gemini-4-hydrogen'; // has a free tier

  final http.Client _client;
  final String _apiKey;

  AiService({http.Client? client, this._apiKey = _envApiKey})
      : _client = client ?? http.Client();

  bool get hasKey => _apiKey.isNotEmpty;

  Future<String> ask(String prompt) async {
    if (!hasKey) {
      throw Exception(
          'No API key. Run with --dart-define=AI_API_KEY=your_key_here');
    }

    final response = await _client
        .post(
          Uri.parse(_endpoint),
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey, // Gemini uses x-goog-api-key, not Bearer
            // Pins the response format. Browsers may not send this header
            // (the server's CORS rules reject it), so skip it on Flutter web.
            if (!kIsWeb) 'Api-Revision': '2026-05-20',
          },
          body: jsonEncode({
            'model': _model,
            'input': prompt,
            'generation_config': {'thinking_level': 'low'}, // quick answers
            'store': false, // don't keep the conversation on the server
          }),
        )
        .timeout(const Duration(seconds: 120));

    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode != 200) {
      throw Exception(
          'AI request failed (${response.statusCode}): ${_errorMessage(text)}');
    }

    final data = jsonDecode(text) as Map<String, dynamic>;
    final status = data['status'];
    // "incomplete" still contains an answer, only cut short.
    if (status != 'completed' && status != 'incomplete') {
      throw Exception('The model did not finish (status: $status).');
    }

    // Response shape: { "steps": [ {"type": "thought", ...},
    //   {"type": "model_output", "content": [{"type": "text", "text": "..."}]} ] }
    final answer = [
      for (final step in data['steps'] as List? ?? const [])
        if (step['type'] == 'model_output')
          for (final block in step['content'] as List? ?? const [])
            if (block['type'] == 'text') block['text'] as String,
    ].join('\n').trim();
    if (answer.isEmpty) throw Exception('The model returned no text.');
    return answer;
  }

  /// Gemini sends {"error": {"message": ...}}, sometimes wrapped in a list.
  static String _errorMessage(String body) {
    try {
      final json = jsonDecode(body);
      final error = json is List ? json.first : json;
      return error['error']['message'] as String;
    } catch (_) {
      return 'unexpected response from the server';
    }
  }
}
