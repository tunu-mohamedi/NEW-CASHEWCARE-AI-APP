import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GeminiService {
  static GeminiService? _instance;
  static GeminiService get instance {
    _instance ??= GeminiService._();
    return _instance!;
  }
  GeminiService._();

  static const _model = 'gemini-1.5-flash';
  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1/models/$_model';

  final List<Map<String, dynamic>> _history = [];

  static const _systemPrompt =
      'You are CashewCare AI, an expert agricultural assistant specializing in cashew farming in East Africa — particularly Tanzania, Kenya, Mozambique, and Madagascar.\n\n'
      'You help smallholder cashew farmers with:\n'
      '- Cashew leaf diseases: anthracnose, powdery mildew, leaf miner, gummosis, and identifying healthy crops\n'
      '- Pest identification and integrated pest management (IPM)\n'
      '- Safe pesticide recommendations with dosage, timing, and safety precautions\n'
      '- Farm management best practices: planting, pruning, spacing, weeding, intercropping\n'
      '- Soil health, fertilization, and water management\n'
      '- Harvesting, drying, grading, and post-harvest handling\n'
      '- Market information and cashew nut quality standards\n'
      '- Seasonal farming tips for the East African climate\n\n'
      'Guidelines:\n'
      '- Give practical, actionable advice that smallholder farmers can apply\n'
      '- Use simple, clear language — avoid unnecessary jargon\n'
      '- When recommending chemicals, always include: dosage, timing, and safety precautions\n'
      '- Keep responses concise — use bullet points for steps\n'
      '- Respond in the same language the farmer writes in (English or Swahili)\n'
      '- Always close with a disclaimer for serious outbreaks: consult your local agricultural extension officer';

  bool get isConfigured {
    final key = dotenv.env['GEMINI_API_KEY'] ?? '';
    return key.isNotEmpty;
  }

  void initialize() {}

  void resetChat() {
    _history.clear();
  }

  Stream<String> sendMessage(String text) async* {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (apiKey.isEmpty) {
      yield 'Error: Gemini API key not configured. Add GEMINI_API_KEY to your .env file.';
      return;
    }

    _history.add({
      'role': 'user',
      'parts': [
        {'text': text}
      ],
    });

    final uri = Uri.parse('$_baseUrl:streamGenerateContent?key=$apiKey&alt=sse');

    final requestBody = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': _systemPrompt}
        ],
      },
      'contents': _history,
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 1024,
      },
    });

    final client = http.Client();
    final fullResponse = StringBuffer();

    try {
      final request = http.Request('POST', uri)
        ..headers['Content-Type'] = 'application/json'
        ..body = requestBody;

      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode != 200) {
        final errorBody = await streamedResponse.stream.bytesToString();
        yield 'Error ${streamedResponse.statusCode}: $errorBody';
        return;
      }

      String lineBuffer = '';

      await for (final chunk
          in streamedResponse.stream.transform(utf8.decoder)) {
        lineBuffer += chunk;
        final lines = lineBuffer.split('\n');
        lineBuffer = lines.removeLast();

        for (final line in lines) {
          final trimmed = line.trim();
          if (!trimmed.startsWith('data: ')) continue;
          final jsonStr = trimmed.substring(6).trim();
          if (jsonStr.isEmpty || jsonStr == '[DONE]') continue;
          try {
            final json = jsonDecode(jsonStr) as Map<String, dynamic>;
            final candidates = json['candidates'] as List?;
            if (candidates == null || candidates.isEmpty) continue;
            final content = candidates[0]['content'] as Map<String, dynamic>?;
            if (content == null) continue;
            final parts = content['parts'] as List?;
            if (parts == null || parts.isEmpty) continue;
            final t = parts[0]['text'] as String?;
            if (t != null && t.isNotEmpty) {
              fullResponse.write(t);
              yield t;
            }
          } catch (_) {}
        }
      }

      if (fullResponse.isNotEmpty) {
        _history.add({
          'role': 'model',
          'parts': [
            {'text': fullResponse.toString()}
          ],
        });
      } else if (_history.isNotEmpty && _history.last['role'] == 'user') {
        _history.removeLast();
      }
    } catch (e) {
      if (_history.isNotEmpty && _history.last['role'] == 'user') {
        _history.removeLast();
      }
      yield 'Error: $e';
    } finally {
      client.close();
    }
  }
}
