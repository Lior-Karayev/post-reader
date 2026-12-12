import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:post_reader/api_service.dart';
import 'package:post_reader/main.dart';
import 'package:post_reader/post.dart';

void main() {
  final samplePosts = [
    {'userId': 1, 'id': 1, 'title': 'First title', 'body': 'First body'},
    {'userId': 1, 'id': 2, 'title': 'Second title', 'body': 'Second body'},
  ];

  group('Post model', () {
    test('fromJson / toJson', () {
      final p = Post.fromJson(samplePosts[0]);
      expect(p.id, 1);
      expect(p.title, 'First title');
      expect(p.toJson(), {'userId': 1, 'title': 'First title', 'body': 'First body'});
      expect(const Post(userId: 1, title: 't', body: 'b').id, isNull);
    });
  });

  group('ApiService', () {
    test('fetchPosts parses the list', () async {
      final api = ApiService(
          client: MockClient((_) async => http.Response(jsonEncode(samplePosts), 200)));
      final posts = await api.fetchPosts();
      expect(posts.length, 2);
      expect(posts[1].title, 'Second title');
    });

    test('fetchPosts throws on non-200', () async {
      final api = ApiService(client: MockClient((_) async => http.Response('', 404)));
      expect(api.fetchPosts(), throwsA(isA<Exception>()));
    });

    test('createPost sends JSON and returns new id', () async {
      final api = ApiService(client: MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.headers['Content-Type'], contains('application/json'));
        final sent = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({...sent, 'id': 101}), 201);
      }));
      final created =
          await api.createPost(const Post(userId: 1, title: 'Hi', body: 'B'));
      expect(created.id, 101);
    });
  });

  group('PostListScreen', () {
    testWidgets('loading -> data, and FAB shows created id', (tester) async {
      final api = ApiService(client: MockClient((req) async {
        if (req.method == 'POST') {
          return http.Response(
              jsonEncode({...jsonDecode(req.body), 'id': 101}), 201);
        }
        return http.Response(jsonEncode(samplePosts), 200);
      }));
      await tester.pumpWidget(MaterialApp(home: PostListScreen(api: api)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('First title'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Created post #101'), findsOneWidget);
    });

    testWidgets('error state and Retry', (tester) async {
      var calls = 0;
      final api = ApiService(client: MockClient((_) async {
        calls++;
        return calls == 1
            ? http.Response('', 500)
            : http.Response(jsonEncode(samplePosts), 200);
      }));
      await tester.pumpWidget(MaterialApp(home: PostListScreen(api: api)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Failed to load posts (500)'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('First title'), findsOneWidget);
    });
  });
}
