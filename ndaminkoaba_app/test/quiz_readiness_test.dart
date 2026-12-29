import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ndaminkoaba_app/core/network/api_client.dart';
import 'package:ndaminkoaba_app/features/lessons/presentation/lesson_screen.dart';
import 'package:ndaminkoaba_app/features/quiz/domain/quiz.dart';
import 'package:ndaminkoaba_app/features/quiz/presentation/quiz_screen.dart';
import 'package:ndaminkoaba_app/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _preparing =
    'The quiz for this lesson is being prepared. You can keep learning.';

/// Placeholder quiz data, with [choices] answers on each of [questions].
Map<String, Object> _quiz({required int questions, int choices = 2}) => {
  'id': 'q',
  'title': 'Lesson Quiz',
  'passingScore': 70,
  'questions': [
    for (var i = 0; i < questions; i++)
      {
        'id': 'q$i',
        'questionText': 'question $i',
        'choices': [
          for (var j = 0; j < choices; j++)
            {'id': 'c$i$j', 'choiceText': 'choice $j'},
        ],
      },
  ],
};

class _Server implements HttpClientAdapter {
  _Server(this.quiz);

  final Map<String, Object> quiz;
  final List<String> posts = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    if (options.method == 'POST') posts.add(path);

    Object body = {'items': <Object>[]};
    if (path == '/lessons/a') {
      body = {
        'id': 'a',
        'moduleId': 'm',
        'title': 'Opened lesson',
        'content': 'meaning: **word**',
        'orderNumber': 1,
      };
    } else if (path == '/courses/c') {
      body = {'id': 'c', 'title': 'A course', 'level': 'BEGINNER'};
    } else if (path == '/quizzes') {
      body = {
        'items': [quiz],
      };
    }

    return ResponseBody.fromString(
      jsonEncode({'data': body}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester tester, _Server server, String location) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final original = ApiClient.dio.httpClientAdapter;
  ApiClient.dio.httpClientAdapter = server;
  addTearDown(() => ApiClient.dio.httpClientAdapter = original);
  FlutterSecureStorage.setMockInitialValues({
    'access_token': 'test-token',
    'user_id': 'u',
  });
  SharedPreferences.setMockInitialValues({});
  for (final name in [
    'xyz.luan/audioplayers',
    'xyz.luan/audioplayers.global',
  ]) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel(name),
      (_) async => null,
    );
  }

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/courses/:courseId/lessons/:lessonId',
        builder: (_, state) => LessonScreen(
          courseId: state.pathParameters['courseId']!,
          lessonId: state.pathParameters['lessonId']!,
        ),
      ),
      GoRoute(
        path: '/courses/:courseId/lessons/:lessonId/quiz',
        builder: (_, state) => QuizScreen(
          courseId: state.pathParameters['courseId']!,
          lessonId: state.pathParameters['lessonId']!,
        ),
      ),
      GoRoute(path: '/courses/:id', builder: (_, _) => const Text('course')),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await _settle(tester);
}

void main() {
  test('a quiz is ready only when every question can be answered', () {
    bool ready(Map<String, Object> json) => Quiz.fromJson(json).isReady;

    expect(ready(_quiz(questions: 2)), isTrue);
    expect(ready(_quiz(questions: 0)), isFalse);
    expect(ready(_quiz(questions: 1, choices: 0)), isFalse);
  });

  testWidgets('a lesson with an empty quiz does not hold the learner back', (
    tester,
  ) async {
    final server = _Server(_quiz(questions: 0));
    await _open(tester, server, '/courses/c/lessons/a');

    expect(find.text('Take Quiz'), findsNothing);
    expect(find.text(_preparing), findsOneWidget);

    await tester.tap(find.text('Finish Lesson'));
    await _settle(tester);

    // Completed as a lesson; no attempt is sent, so nothing counts as passed.
    expect(server.posts, contains('/progress'));
    expect(server.posts, isNot(contains('/quiz-attempts')));
  });

  testWidgets('a lesson with a ready quiz still asks for it', (tester) async {
    await _open(tester, _Server(_quiz(questions: 1)), '/courses/c/lessons/a');

    expect(find.text('Take Quiz'), findsOneWidget);
    expect(find.text('Finish Lesson'), findsNothing);
    expect(find.text(_preparing), findsNothing);
  });

  testWidgets('the address of an empty quiz offers no empty form', (
    tester,
  ) async {
    await _open(
      tester,
      _Server(_quiz(questions: 0)),
      '/courses/c/lessons/a/quiz',
    );

    expect(find.text('Submit Quiz'), findsNothing);
    expect(find.text(_preparing), findsOneWidget);

    // Opened by address there is nothing to go back to, so it names the lesson.
    await tester.tap(find.text('Back to the lesson'));
    await _settle(tester);

    expect(find.text('Opened lesson'), findsOneWidget);
  });
}
