import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/feed_item.dart';
import '../domain/swipe_action.dart';
import 'db/app_database.dart';

/// Everything read from disk once, before the first screen is shown.
/// Reading it up front (instead of lazily) means a feed that finishes quickly
/// can never add stories the user already swiped, and nothing "flashes in".
@immutable
class StoreSnapshot {
  const StoreSnapshot({
    this.saved = const [],
    this.seen = const {},
    this.seenTitles = const {},
    this.taste = const {},
    this.prefs = const {},
  });

  static const empty = StoreSnapshot();

  /// Newest first.
  final List<FeedItem> saved;

  /// Story id → what the user did with it.
  final Map<String, SwipeAction> seen;
  final Set<String> seenTitles;
  final Map<String, double> taste;
  final Map<String, String> prefs;
}

/// Where the app's own data lives. Writes are fire-and-forget: the in-memory
/// state is the truth while the app runs, and the store keeps a copy in the
/// same order. A failed write never breaks the app.
abstract class AppStore {
  Future<void> recordSwipe(FeedItem item, SwipeAction action, Map<String, double> tasteDelta, {required bool addSaved});
  Future<void> undoSwipe(FeedItem item, Map<String, double> tasteDelta, {required bool removeSaved});
  Future<void> setSaved(FeedItem item, bool saved);
  Future<void> adjustTaste(Map<String, double> delta);
  Future<void> clearTaste();
  Future<void> setPref(String key, String? value);

  /// Completes when every write queued so far has finished.
  Future<void> flush();
  Future<void> close();
}

/// Used in tests and as a fallback when the database can't be opened.
class NullStore implements AppStore {
  const NullStore();
  @override
  Future<void> recordSwipe(FeedItem item, SwipeAction action, Map<String, double> d, {required bool addSaved}) async {}
  @override
  Future<void> undoSwipe(FeedItem item, Map<String, double> d, {required bool removeSaved}) async {}
  @override
  Future<void> setSaved(FeedItem item, bool saved) async {}
  @override
  Future<void> adjustTaste(Map<String, double> delta) async {}
  @override
  Future<void> clearTaste() async {}
  @override
  Future<void> setPref(String key, String? value) async {}
  @override
  Future<void> flush() async {}
  @override
  Future<void> close() async {}
}

final storeProvider = Provider<AppStore>((_) => const NullStore());
final snapshotProvider = Provider<StoreSnapshot>((_) => StoreSnapshot.empty);

/// Runs jobs strictly one after another, in the order they were added, and
/// keeps going if one fails. This is what keeps the saved copy in step with
/// the screen when the user swipes faster than the disk can write.
class PersistQueue {
  Future<void> _tail = Future.value();

  Future<void> add(Future<void> Function() job, {void Function(Object error)? onError}) {
    final done = _tail.then((_) => job());
    final settled = done.then<void>(
      (_) {},
      onError: (Object e, StackTrace st) {
        debugPrint('Tindex: could not save ($e)');
        onError?.call(e);
      },
    );
    _tail = settled; // a failed job must not poison the jobs behind it
    return settled;
  }

  Future<void> flush() => _tail;
}

class DriftStore implements AppStore {
  DriftStore(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// Opens (or creates) the database file in the app's own storage.
  static DriftStore open() => DriftStore(AppDatabase(driftDatabase(name: 'tindex')));

  final AppDatabase _db;
  final DateTime Function() _clock;
  final _queue = PersistQueue();

  static const maxSeen = 5000;
  static const seenKeepFor = Duration(days: 45);

  int get _now => _clock().millisecondsSinceEpoch;

  /// Reads everything. Run once at start-up, before any write.
  Future<StoreSnapshot> load() async {
    await _prune();
    final savedRows = await (_db.select(_db.savedStories)..orderBy([(t) => OrderingTerm.desc(t.savedAt)])).get();
    final seenRows = await _db.select(_db.seenStories).get();
    final tasteRows = await _db.select(_db.tasteWeights).get();
    final prefRows = await _db.select(_db.prefs).get();

    final saved = <FeedItem>[];
    for (final r in savedRows) {
      try {
        saved.add(FeedItem.fromJson((jsonDecode(r.json) as Map).cast<String, Object?>()));
      } catch (_) {
        // One unreadable row shouldn't hide the rest.
      }
    }
    final seen = <String, SwipeAction>{};
    for (final r in seenRows) {
      final a = SwipeAction.values.where((v) => v.name == r.action).firstOrNull;
      if (a != null) seen[r.id] = a;
    }
    return StoreSnapshot(
      saved: saved,
      seen: seen,
      seenTitles: {for (final r in seenRows) r.titleKey},
      taste: {for (final r in tasteRows) r.feature: r.weight},
      prefs: {for (final r in prefRows) r.key: r.value},
    );
  }

  /// Old swipes are forgotten: the stories have left the feeds by then.
  Future<void> _prune() async {
    final cutoff = _clock().subtract(seenKeepFor).millisecondsSinceEpoch;
    await (_db.delete(_db.seenStories)..where((t) => t.seenAt.isSmallerThanValue(cutoff))).go();
    await _db.customStatement(
      'DELETE FROM seen_stories WHERE id NOT IN '
      '(SELECT id FROM seen_stories ORDER BY seen_at DESC LIMIT $maxSeen)',
    );
  }

  // ---- writes: each one is a single transaction, queued in order ----

  @override
  Future<void> recordSwipe(
    FeedItem item,
    SwipeAction action,
    Map<String, double> tasteDelta, {
    required bool addSaved,
  }) {
    final now = _now;
    return _queue.add(
      () => _db.transaction(() async {
        await _db
            .into(_db.seenStories)
            .insertOnConflictUpdate(
              SeenStoriesCompanion.insert(
                id: item.id,
                action: action.name,
                seenAt: now,
                titleKey: FeedItem.normalizeTitle(item.title),
              ),
            );
        if (addSaved) await _putSaved(item, now);
        await _bumpTaste(tasteDelta, 1);
      }),
    );
  }

  @override
  Future<void> undoSwipe(FeedItem item, Map<String, double> tasteDelta, {required bool removeSaved}) {
    return _queue.add(
      () => _db.transaction(() async {
        await (_db.delete(_db.seenStories)..where((t) => t.id.equals(item.id))).go();
        if (removeSaved) await (_db.delete(_db.savedStories)..where((t) => t.id.equals(item.id))).go();
        await _bumpTaste(tasteDelta, -1);
      }),
    );
  }

  @override
  Future<void> setSaved(FeedItem item, bool saved) {
    final now = _now;
    return _queue.add(() async {
      if (saved) {
        await _putSaved(item, now);
      } else {
        await (_db.delete(_db.savedStories)..where((t) => t.id.equals(item.id))).go();
      }
    });
  }

  @override
  Future<void> adjustTaste(Map<String, double> delta) => _queue.add(() => _db.transaction(() => _bumpTaste(delta, 1)));

  @override
  Future<void> clearTaste() => _queue.add(() => _db.delete(_db.tasteWeights).go().then((_) {}));

  @override
  Future<void> setPref(String key, String? value) => _queue.add(() async {
    if (value == null) {
      await (_db.delete(_db.prefs)..where((t) => t.key.equals(key))).go();
    } else {
      await _db.into(_db.prefs).insertOnConflictUpdate(PrefsCompanion.insert(key: key, value: value));
    }
  });

  Future<void> _putSaved(FeedItem item, int at) => _db
      .into(_db.savedStories)
      .insertOnConflictUpdate(SavedStoriesCompanion.insert(id: item.id, json: jsonEncode(item.toJson()), savedAt: at));

  Future<void> _bumpTaste(Map<String, double> delta, int sign) async {
    if (delta.isEmpty) return;
    for (final e in delta.entries) {
      await _db.customInsert(
        'INSERT INTO taste_weights (feature, weight) VALUES (?, ?) '
        'ON CONFLICT(feature) DO UPDATE SET weight = weight + excluded.weight',
        variables: [Variable<String>(e.key), Variable<double>(e.value * sign)],
        updates: {_db.tasteWeights},
      );
    }
    // Weights that cancel out are removed, same as in memory.
    await _db.customStatement('DELETE FROM taste_weights WHERE abs(weight) < 1e-9');
  }

  @override
  Future<void> flush() => _queue.flush();

  @override
  Future<void> close() async {
    await _queue.flush();
    await _db.close();
  }
}
