import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/courses/data/enrollment_repository.dart';
import '../../features/progress/data/progress_repository.dart';
import 'storage_service.dart';

enum SyncOpType { markLessonComplete, ensureEnrolled }

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.type,
    required this.payload,
    required this.queuedAt,
  });

  final String id;
  final SyncOpType type;
  final Map<String, dynamic> payload;
  final DateTime queuedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'payload': payload,
    'queuedAt': queuedAt.toIso8601String(),
  };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    return SyncQueueItem(
      id: json['id'] ?? '',
      type: SyncOpType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => SyncOpType.markLessonComplete,
      ),
      payload: (json['payload'] as Map).cast<String, dynamic>(),
      queuedAt: DateTime.tryParse(json['queuedAt'] ?? '') ?? DateTime.now(),
    );
  }
}

/// A `shared_preferences`-backed queue of writes that failed because the
/// device had no connectivity — `POST /progress` (lesson completion) and
/// `POST /enrollments` are both idempotent server-side (upsert / swallowed
/// 409), so replaying a queued op that already landed is harmless. Replay
/// is driven externally (connectivity restore, app resume — see
/// `main.dart`), not by a timer here.
///
/// Three properties matter for correctness:
///
/// * **Per account.** The server records a learner's writes against whoever is
///   signed in, ignoring the `userId` in the body. So an op queued by one
///   account must never be replayed while another is signed in, or it would be
///   credited to the wrong person. Replay only sends the current account's
///   ops; the others stay queued until their owner signs back in.
/// * **One replay at a time.** The connectivity listener and the app-resume
///   hook can fire together; overlapping replays would send every op twice.
/// * **No poison items.** An op the server rejects for good (the lesson was
///   deleted, the payload is invalid) is dropped instead of retried forever.
///   Only failures that may clear up — offline, timeouts, 5xx, 401, 429 — are
///   kept.
class SyncQueueService {
  SyncQueueService({
    Future<void> Function(SyncQueueItem item)? executor,
    Future<String?> Function()? currentUserId,
  }) : _executor = executor ?? _execute,
       _currentUserId = currentUserId ?? StorageService.getUserId;

  static const _key = 'sync_queue_items';

  final Future<void> Function(SyncQueueItem item) _executor;
  final Future<String?> Function() _currentUserId;

  /// Serialises every read-modify-write of the stored list, so an `enqueue`
  /// that lands mid-replay is not overwritten by the replay's `remove`.
  static Future<void> _storageLock = Future.value();

  /// The replay currently running, if any; later callers share it.
  static Future<void>? _replayInFlight;

  static Future<T> _synchronized<T>(Future<T> Function() action) {
    final result = _storageLock.then((_) => action());
    _storageLock = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<List<Map<String, dynamic>>> _readRaw() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeRaw(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(items));
  }

  Future<void> enqueue(SyncOpType type, Map<String, dynamic> payload) {
    return _synchronized(() async {
      final items = await _readRaw();
      items.add(
        SyncQueueItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 32)}',
          type: type,
          payload: payload,
          queuedAt: DateTime.now(),
        ).toJson(),
      );
      await _writeRaw(items);
    });
  }

  /// Every queued item that can still be read. An entry that fails to parse is
  /// skipped rather than allowed to break the whole queue.
  Future<List<SyncQueueItem>> getAll() async {
    final raw = await _synchronized(_readRaw);
    final items = <SyncQueueItem>[];
    for (final entry in raw) {
      try {
        items.add(SyncQueueItem.fromJson(entry));
      } catch (_) {
        // Malformed entry — ignore it.
      }
    }
    return items;
  }

  Future<void> _remove(String id) {
    return _synchronized(() async {
      final items = await _readRaw();
      items.removeWhere((item) => item['id'] == id);
      await _writeRaw(items);
    });
  }

  /// Replays the signed-in account's queued ops against the server, in
  /// original order, removing each on success. A call made while a replay is
  /// already running waits for that one instead of starting a second.
  Future<void> replayAll() {
    return _replayInFlight ??= _replay().whenComplete(() {
      _replayInFlight = null;
    });
  }

  Future<void> _replay() async {
    final userId = await _currentUserId();
    // Signed out: there is nobody to credit the ops to. They stay queued.
    if (userId == null || userId.isEmpty) return;

    final items = await getAll();
    for (final item in items) {
      if (item.payload['userId'] != userId) continue;

      try {
        await _executor(item);
        await _remove(item.id);
      } on DioException catch (e) {
        if (_isPermanentFailure(e)) {
          await _remove(item.id);
        } else if (e.response?.statusCode == 401) {
          // The session is gone, so every remaining op would fail the same
          // way. Stop and try again after the next sign-in.
          return;
        }
        // Otherwise (offline, timeout, 5xx, 429): keep it for the next replay.
      } catch (_) {
        // Not a network error, so the payload itself is unusable (a missing
        // or wrongly typed field). Retrying can never fix that.
        await _remove(item.id);
      }
    }
  }

  /// A response that retrying cannot change: the request itself is wrong or
  /// refers to something that no longer exists. 401 (signed out), 408 and 429
  /// (temporary) and 5xx (server trouble) are not permanent.
  static bool _isPermanentFailure(DioException e) {
    final status = e.response?.statusCode;
    if (status == null) return false;
    if (status == 401 || status == 408 || status == 429) return false;
    return status >= 400 && status < 500;
  }

  static Future<void> _execute(SyncQueueItem item) async {
    switch (item.type) {
      case SyncOpType.markLessonComplete:
        await ProgressRepository().markLessonComplete(
          userId: item.payload['userId'] as String,
          lessonId: item.payload['lessonId'] as String,
          score: item.payload['score'] as int?,
          queueIfOffline: false,
        );
      case SyncOpType.ensureEnrolled:
        await EnrollmentRepository().ensureEnrolled(
          userId: item.payload['userId'] as String,
          courseId: item.payload['courseId'] as String,
          queueIfOffline: false,
        );
    }
  }
}
