import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/core/services/sync_queue_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

DioException _httpError(int status) {
  final options = RequestOptions(path: '/progress');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status),
  );
}

DioException _offline() {
  return DioException(
    requestOptions: RequestOptions(path: '/progress'),
    type: DioExceptionType.connectionError,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> queueLesson(String userId, String lessonId) {
    return SyncQueueService().enqueue(SyncOpType.markLessonComplete, {
      'userId': userId,
      'lessonId': lessonId,
    });
  }

  test('replays only the signed-in account\'s ops and keeps the rest', () async {
    await queueLesson('alice', 'l1');
    await queueLesson('bob', 'l2');

    final sent = <String>[];
    final queue = SyncQueueService(
      executor: (item) async => sent.add(item.payload['lessonId'] as String),
      currentUserId: () async => 'bob',
    );
    await queue.replayAll();

    expect(sent, ['l2']);
    final left = await queue.getAll();
    expect(left.map((i) => i.payload['userId']), ['alice']);
  });

  test('does nothing while signed out', () async {
    await queueLesson('alice', 'l1');
    var calls = 0;
    final queue = SyncQueueService(
      executor: (_) async => calls++,
      currentUserId: () async => null,
    );
    await queue.replayAll();

    expect(calls, 0);
    expect(await queue.getAll(), hasLength(1));
  });

  test('keeps ops that failed for a temporary reason', () async {
    await queueLesson('alice', 'offline');
    await queueLesson('alice', 'server-down');
    await queueLesson('alice', 'throttled');

    final failures = {
      'offline': _offline(),
      'server-down': _httpError(503),
      'throttled': _httpError(429),
    };
    final queue = SyncQueueService(
      executor: (item) async => throw failures[item.payload['lessonId']]!,
      currentUserId: () async => 'alice',
    );
    await queue.replayAll();

    expect(await queue.getAll(), hasLength(3));
  });

  test('drops ops the server rejects for good', () async {
    await queueLesson('alice', 'deleted');
    await queueLesson('alice', 'invalid');

    final failures = {'deleted': _httpError(404), 'invalid': _httpError(400)};
    final queue = SyncQueueService(
      executor: (item) async => throw failures[item.payload['lessonId']]!,
      currentUserId: () async => 'alice',
    );
    await queue.replayAll();

    expect(await queue.getAll(), isEmpty);
  });

  test('stops at a 401 and keeps everything for the next sign-in', () async {
    await queueLesson('alice', 'l1');
    await queueLesson('alice', 'l2');

    var calls = 0;
    final queue = SyncQueueService(
      executor: (_) async {
        calls++;
        throw _httpError(401);
      },
      currentUserId: () async => 'alice',
    );
    await queue.replayAll();

    expect(calls, 1);
    expect(await queue.getAll(), hasLength(2));
  });

  test('drops an op whose payload is unusable', () async {
    await queueLesson('alice', 'l1');
    final queue = SyncQueueService(
      executor: (_) async => throw TypeError(),
      currentUserId: () async => 'alice',
    );
    await queue.replayAll();

    expect(await queue.getAll(), isEmpty);
  });

  test('overlapping replays send each op once', () async {
    await queueLesson('alice', 'l1');
    await queueLesson('alice', 'l2');

    final gate = Completer<void>();
    final sent = <String>[];
    final queue = SyncQueueService(
      executor: (item) async {
        await gate.future;
        sent.add(item.payload['lessonId'] as String);
      },
      currentUserId: () async => 'alice',
    );

    final first = queue.replayAll();
    final second = queue.replayAll();
    gate.complete();
    await Future.wait([first, second]);

    expect(sent, ['l1', 'l2']);
    expect(await queue.getAll(), isEmpty);
  });

  test('an op queued during a replay is not lost', () async {
    await queueLesson('alice', 'l1');

    final gate = Completer<void>();
    final queue = SyncQueueService(
      executor: (_) => gate.future,
      currentUserId: () async => 'alice',
    );

    final replay = queue.replayAll();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await queueLesson('alice', 'l2');
    gate.complete();
    await replay;

    final left = await queue.getAll();
    expect(left.map((i) => i.payload['lessonId']), ['l2']);
  });

  test('a corrupt entry does not hide the good ones', () async {
    SharedPreferences.setMockInitialValues({
      'sync_queue_items':
          '[{"id":"a","type":"markLessonComplete","payload":"oops","queuedAt":"x"},'
          '{"id":"b","type":"markLessonComplete","payload":{"userId":"alice","lessonId":"l1"},"queuedAt":"2026-01-01T00:00:00.000"}]',
    });
    final items = await SyncQueueService().getAll();

    expect(items.map((i) => i.id), ['b']);
  });
}
