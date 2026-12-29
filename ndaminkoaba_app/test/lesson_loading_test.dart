import 'dart:async';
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
import 'package:ndaminkoaba_app/l10n/app_localizations.dart';

const _delay = Duration(seconds: 1);

/// Answers every request after one second, and records what was asked when.
class _SlowServer implements HttpClientAdapter {
  _SlowServer({this.failing = const {}});

  /// Paths that answer with a server error.
  final Set<String> failing;
  final List<String> started = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    started.add(path);
    await Future<void>.delayed(_delay);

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
    }

    return ResponseBody.fromString(
      jsonEncode({'data': body}),
      failing.contains(path) ? 500 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _lessonData = [
  '/lessons/a',
  '/quizzes',
  '/lesson-images',
  '/vocabulary',
  '/courses/c',
  '/bookmarks',
  '/progress',
];

Future<void> _open(WidgetTester tester, _SlowServer server) async {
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
    initialLocation: '/courses/c/lessons/a',
    routes: [
      GoRoute(
        path: '/courses/:courseId/lessons/:lessonId',
        builder: (_, state) => LessonScreen(
          courseId: state.pathParameters['courseId']!,
          lessonId: state.pathParameters['lessonId']!,
        ),
      ),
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
}

/// Lets the given number of server round trips finish.
Future<void> _roundTrips(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(_delay);
    for (var j = 0; j < 5; j++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  }
}

void main() {
  testWidgets('asks for the lesson data all at once', (tester) async {
    final server = _SlowServer();
    await _open(tester, server);
    // No server answer has arrived yet.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }

    expect(server.started, containsAll(_lessonData));

    // The list of neighbouring lessons needs the lesson first, so the page
    // is ready after two round trips.
    await _roundTrips(tester, 2);
    expect(find.text('Opened lesson'), findsOneWidget);

    await _roundTrips(tester, 3);
  });

  testWidgets('still opens when the optional requests fail', (tester) async {
    final server = _SlowServer(failing: {..._lessonData.skip(1), '/lessons'});
    await _open(tester, server);

    await _roundTrips(tester, 9);

    expect(find.text('Opened lesson'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the error view when the lesson cannot be read', (
    tester,
  ) async {
    final server = _SlowServer(failing: {'/lessons/a', '/vocabulary'});
    await _open(tester, server);

    await _roundTrips(tester, 9);

    expect(find.text('Opened lesson'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
