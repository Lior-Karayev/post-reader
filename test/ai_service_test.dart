import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:post_reader/ai_service.dart';
import 'package:post_reader/ask_ai_screen.dart';

// Same shape as a real Interactions API reply.
Map<String, dynamic> reply(String text, {String status = 'completed'}) => {
      'status': status,
      'steps': [
        {'type': 'thought', 'signature': 'abc'},
        {
          'type': 'model_output',
          'content': [
            {'type': 'text', 'text': text},
          ],
        },
      ],
    };

AiService service(Object body, {int code = 200, String key = 'test-key'}) =>
    AiService(
      apiKey: key,
      client: MockClient((_) async => http.Response.bytes(
          utf8.encode(body is String ? body : jsonEncode(body)), code)),
    );

Matcher throwsMessage(String text) =>
    throwsA(predicate((e) => e.toString().contains(text), 'contains "$text"'));

void main() {
  group('AiService', () {
    test('sends the prompt and key to Gemini and returns the text', () async {
      late http.Request sent;
      final ai = AiService(
        apiKey: 'test-key',
        client: MockClient((req) async {
          sent = req;
          return http.Response.bytes(
              utf8.encode(jsonEncode(reply('שלום'))), 200);
        }),
      );

      expect(await ai.ask('Say hello in Hebrew'), 'שלום');
      expect(sent.method, 'POST');
      expect(sent.url.host, 'generativelanguage.googleapis.com');
      expect(sent.url.toString(), isNot(contains('test-key')));
      expect(sent.headers['x-goog-api-key'], 'test-key');
      final body = jsonDecode(sent.body) as Map<String, dynamic>;
      expect(body['input'], 'Say hello in Hebrew');
      expect(body['store'], false);
    });

    test('missing key', () {
      expect(service(reply('x'), key: '').ask('hi'), throwsMessage('No API key'));
    });

    test('shows the server message when the error is inside a list', () {
      final ai = service([
        {
          'error': {'code': 400, 'message': 'API key not valid.'}
        }
      ], code: 400);
      expect(ai.ask('hi'), throwsMessage('(400): API key not valid.'));
    });

    test('shows the server message when the error is a plain object', () {
      final ai = service({
        'error': {'code': 429, 'message': 'Quota exceeded.'}
      }, code: 429);
      expect(ai.ask('hi'), throwsMessage('(429): Quota exceeded.'));
    });

    test('error page that is not JSON', () {
      expect(service('<html>Bad gateway</html>', code: 502).ask('hi'),
          throwsMessage('(502)'));
    });

    test('failed status and empty answer', () {
      expect(service({'status': 'failed'}).ask('hi'), throwsMessage('failed'));
      expect(service({'status': 'completed', 'steps': []}).ask('hi'),
          throwsMessage('no text'));
    });
  });

  group('AskAiScreen', () {
    Future<void> send(WidgetTester tester, AiService ai) async {
      await tester.pumpWidget(MaterialApp(home: AskAiScreen(ai: ai)));
      await tester.enterText(find.byType(TextField), 'hi');
      await tester.tap(find.text('Send'));
      await tester.pump();
    }

    testWidgets('spinner, then the answer', (tester) async {
      await send(tester, service(reply('Hello there')));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Hello there'), findsOneWidget);
    });

    testWidgets('error message', (tester) async {
      await send(tester, service('oops', code: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('AI request failed (500)'), findsOneWidget);
    });
  });
}
