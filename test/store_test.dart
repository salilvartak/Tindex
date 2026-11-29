import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tindex/core/sample_data.dart';
import 'package:tindex/data/db/app_database.dart';
import 'package:tindex/data/store.dart';
import 'package:tindex/domain/app_state.dart';
import 'package:tindex/domain/deck_controller.dart';
import 'package:tindex/domain/feed_item.dart';

FeedItem story(String id, {String feed = 'BBC News', String? category = 'World'}) => FeedItem(
  id: id,
  kind: ItemKind.news,
  title: 'Story $id',
  feed: feed,
  source: feed,
  url: 'https://example.com/$id',
  publishedAt: DateTime.utc(2026, 11, 29),
  category: category,
);

AppDatabase memoryDb() => AppDatabase(NativeDatabase.memory());

/// A fresh app run on top of [store]: loads the snapshot and builds the providers.
Future<ProviderContainer> boot(DriftStore store, {List<FeedItem> seed = const []}) async {
  final snapshot = await store.load();
  final c = ProviderContainer(
    overrides: [
      storeProvider.overrideWithValue(store),
      snapshotProvider.overrideWithValue(snapshot),
      seedItemsProvider.overrideWithValue(seed),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  // Tests open several databases on purpose (to simulate restarts).
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('DriftStore', () {
    late DriftStore store;
    setUp(() => store = DriftStore(memoryDb()));
    tearDown(() => store.close());

    test('starts empty', () async {
      final s = await store.load();
      expect(s.saved, isEmpty);
      expect(s.seen, isEmpty);
      expect(s.taste, isEmpty);
      expect(s.prefs, isEmpty);
    });

    test('a swipe is saved as one unit: seen, taste and (for save) the story itself', () async {
      final a = story('a'), b = story('b');
      await store.recordSwipe(a, SwipeAction.like, {'cat:World': 1, 'src:BBC News': 1}, addSaved: false);
      await store.recordSwipe(b, SwipeAction.save, const {}, addSaved: true);
      final s = await store.load();
      expect(s.seen, {'a': SwipeAction.like, 'b': SwipeAction.save});
      expect(s.seenTitles, {'story a', 'story b'});
      expect(s.taste, {'cat:World': 1.0, 'src:BBC News': 1.0});
      expect(s.saved.map((i) => i.id), ['b']);
      expect(s.saved.single.title, 'Story b'); // whole story kept, readable offline
    });

    test('undo removes exactly what the swipe added', () async {
      final a = story('a');
      await store.recordSwipe(a, SwipeAction.like, {'cat:World': 1}, addSaved: false);
      await store.recordSwipe(story('b'), SwipeAction.like, {'cat:World': 1}, addSaved: false);
      await store.undoSwipe(a, {'cat:World': 1}, removeSaved: false);
      final s = await store.load();
      expect(s.seen.keys, ['b']);
      expect(s.taste, {'cat:World': 1.0});
    });

    test('weights that cancel out are removed', () async {
      await store.adjustTaste({'cat:Tech': 0.5});
      await store.adjustTaste({'cat:Tech': -0.5});
      expect((await store.load()).taste, isEmpty);
    });

    test('clearing taste keeps swipes and saved stories', () async {
      await store.recordSwipe(story('a'), SwipeAction.save, {'cat:World': 1}, addSaved: true);
      await store.clearTaste();
      final s = await store.load();
      expect(s.taste, isEmpty);
      expect(s.seen.keys, ['a']);
      expect(s.saved, hasLength(1));
    });

    test('saved stories come back newest first', () async {
      var t = DateTime.utc(2026, 11, 29, 10);
      final s2 = DriftStore(memoryDb(), clock: () => t = t.add(const Duration(minutes: 1)));
      addTearDown(s2.close);
      await s2.setSaved(story('first'), true);
      await s2.setSaved(story('second'), true);
      await s2.setSaved(story('third'), true);
      await s2.setSaved(story('second'), false);
      expect((await s2.load()).saved.map((i) => i.id), ['third', 'first']);
    });

    test('settings can be set, changed and removed', () async {
      await store.setPref('theme', 'dark');
      await store.setPref('theme', 'light');
      await store.setPref('explore', '25');
      await store.setPref('explore', null);
      expect((await store.load()).prefs, {'theme': 'light'});
    });

    test('swipes older than 45 days are forgotten, recent ones kept', () async {
      final db = memoryDb();
      final old = DriftStore(db, clock: () => DateTime.now().subtract(const Duration(days: 60)));
      await old.recordSwipe(story('ancient'), SwipeAction.skip, const {}, addSaved: false);
      final now = DriftStore(db);
      await now.recordSwipe(story('recent'), SwipeAction.skip, const {}, addSaved: false);
      expect((await now.load()).seen.keys, ['recent']);
      await now.close();
    });

    test('only the newest 5000 swipes are kept', () async {
      final db = memoryDb();
      final s = DriftStore(db);
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.batch(
        (b) => b.insertAll(db.seenStories, [
          for (var i = 0; i < 5100; i++)
            SeenStoriesCompanion.insert(id: 'id$i', action: 'skip', seenAt: now - i, titleKey: 't$i'),
        ]),
      );
      final snap = await s.load();
      expect(snap.seen, hasLength(5000));
      expect(snap.seen.containsKey('id0'), isTrue);
      expect(snap.seen.containsKey('id5099'), isFalse);
      await s.close();
    });

    test('an unreadable saved row is skipped, the rest still load', () async {
      final db = memoryDb();
      final s = DriftStore(db);
      await s.setSaved(story('good'), true);
      await db
          .into(db.savedStories)
          .insert(SavedStoriesCompanion(id: const Value('bad'), json: const Value('{not json'), savedAt: Value(1)));
      expect((await s.load()).saved.map((i) => i.id), ['good']);
      await s.close();
    });
  });

  group('PersistQueue', () {
    test('runs jobs in order even when earlier ones are slower', () async {
      final q = PersistQueue();
      final order = <int>[];
      unawaited(
        q.add(() async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          order.add(1);
        }),
      );
      unawaited(q.add(() async => order.add(2)));
      unawaited(
        q.add(() async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          order.add(3);
        }),
      );
      await q.flush();
      expect(order, [1, 2, 3]);
    });

    test('a failing job is reported but does not stop the jobs behind it', () async {
      final q = PersistQueue();
      final ran = <String>[];
      final errors = <Object>[];
      unawaited(q.add(() async => ran.add('a')));
      unawaited(q.add(() async => throw StateError('disk full'), onError: errors.add));
      unawaited(q.add(() async => ran.add('c')));
      await q.flush();
      expect(ran, ['a', 'c']);
      expect(errors.single, isA<StateError>());
    });
  });

  group('the app on top of the store', () {
    test('a restart restores saved stories, taste, stats and settings', () async {
      final dir = await Directory.systemTemp.createTemp('tindex_test');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/app.db');

      // ---- first run ----
      var store = DriftStore(AppDatabase(NativeDatabase(file)));
      var c = await boot(store, seed: sampleItems());
      final deck = c.read(deckProvider.notifier);
      deck.swipe('s1', SwipeAction.like); // World + Sample feed
      deck.swipe('s2', SwipeAction.skip); // hn
      deck.swipe('s3', SwipeAction.save);
      deck.seedTopics(['Tech']);
      c.read(settingsProvider.notifier)
        ..setDark(true)
        ..setExplore(30)
        ..setTextSize(TextSize.l)
        ..toggleSource('NPR');
      c.read(appStageProvider.notifier).finishOnboarding();
      final before = c.read(deckProvider);
      await store.close();
      c.dispose();

      // ---- second run: same file, brand-new app ----
      store = DriftStore(AppDatabase(NativeDatabase(file)));
      c = await boot(store); // the real app starts with an empty deck; the feed fills it
      final after = c.read(deckProvider);
      expect(after.saved.map((i) => i.id), ['s3']);
      expect(after.taste, before.taste);
      expect(after.swipedCount, 3);
      expect(after.likedCount, 1);
      expect(after.seen.keys, unorderedEquals(['s1', 's2', 's3']));

      final settings = c.read(settingsProvider);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.explorePercent, 30);
      expect(settings.textSize, TextSize.l);
      expect(settings.disabledSources, {'NPR'});
      expect(c.read(appStageProvider), AppStage.home); // no login or topics again

      // The same stories coming back from the feed are not shown again.
      final cardsAdded = c.read(deckProvider.notifier).appendFresh(sampleItems());
      expect(cardsAdded, 4); // s4..s7 only: s1..s3 were swiped last time
      await store.close();
    });

    test('seeded stories already swiped last time are filtered by headline too', () async {
      final store = DriftStore(memoryDb());
      var c = await boot(store, seed: [story('x')]);
      c.read(deckProvider.notifier).swipe('x', SwipeAction.skip);
      await store.flush();
      c = await boot(store);
      // same headline, different link
      final sameTitleNewLink = FeedItem(
        id: 'other-id',
        kind: ItemKind.news,
        title: 'Story x',
        feed: 'NPR',
        source: 'NPR',
        url: 'https://npr.example/other',
        publishedAt: DateTime.utc(2026, 11, 29),
      );
      expect(c.read(deckProvider.notifier).appendFresh([sameTitleNewLink, story('y')]), 1);
      await store.close();
    });

    test('undoing a save removes it from disk, undoing a like restores the taste', () async {
      final store = DriftStore(memoryDb());
      final c = await boot(store, seed: [story('a'), story('b')]);
      final deck = c.read(deckProvider.notifier);
      deck.swipe('a', SwipeAction.like);
      deck.swipe('b', SwipeAction.save);
      deck.undo();
      deck.undo();
      await store.flush();
      final s = await store.load();
      expect(s.saved, isEmpty);
      expect(s.seen, isEmpty);
      expect(s.taste, isEmpty);
      await store.close();
    });

    test('a story saved from the article screen survives, and unsaving removes it', () async {
      final store = DriftStore(memoryDb());
      final c = await boot(store, seed: [story('a')]);
      final deck = c.read(deckProvider.notifier);
      deck.toggleSave(story('a'));
      await store.flush();
      expect((await store.load()).saved.map((i) => i.id), ['a']);
      deck.toggleSave(story('a'));
      await store.flush();
      expect((await store.load()).saved, isEmpty);
      await store.close();
    });

    test('reset taste clears it on disk and undo cannot bring the old weights back', () async {
      final store = DriftStore(memoryDb());
      final c = await boot(store, seed: [story('a')]);
      final deck = c.read(deckProvider.notifier);
      deck.swipe('a', SwipeAction.like);
      deck.resetTaste();
      deck.undo();
      await store.flush();
      expect(c.read(deckProvider).taste, isEmpty);
      expect((await store.load()).taste, isEmpty);
      await store.close();
    });

    test('whatever order things happen in, the disk ends up matching the screen', () async {
      // A seeded random mix of fast swipes, undos, saves and resets. Writes go
      // through the queue, so after flush() the saved copy must equal the live state.
      for (final seed in [1, 2, 3, 4, 5]) {
        final rnd = Random(seed);
        final store = DriftStore(memoryDb());
        final items = [
          for (var i = 0; i < 60; i++)
            story('s$i', feed: i.isEven ? 'BBC News' : 'NPR', category: ['World', 'Tech', 'Sports'][i % 3]),
        ];
        final c = await boot(store, seed: items);
        final deck = c.read(deckProvider.notifier);

        for (var step = 0; step < 300; step++) {
          switch (rnd.nextInt(10)) {
            case 0 || 1 || 2 || 3:
              final top = c.read(deckProvider).current;
              if (top != null) deck.swipe(top.id, SwipeAction.values[rnd.nextInt(3)]);
            case 4 || 5:
              deck.undo();
            case 6:
              deck.toggleSave(items[rnd.nextInt(items.length)]);
            case 7:
              deck.seedTopics(['Tech', 'Sports'].take(1 + rnd.nextInt(2)));
            case 8:
              if (rnd.nextInt(8) == 0) deck.resetTaste();
            default:
              final stale = items[rnd.nextInt(items.length)].id; // swipe for a card not on top
              deck.swipe(stale, SwipeAction.like);
          }
        }
        await store.flush();

        final live = c.read(deckProvider);
        final disk = await store.load();
        expect(disk.saved.map((i) => i.id).toSet(), live.saved.map((i) => i.id).toSet(), reason: 'saved, seed $seed');
        expect(disk.seen, live.seen, reason: 'seen, seed $seed');
        expect(disk.taste.keys.toSet(), live.taste.keys.toSet(), reason: 'taste keys, seed $seed');
        for (final k in live.taste.keys) {
          expect(disk.taste[k]!, closeTo(live.taste[k]!, 1e-9), reason: 'taste $k, seed $seed');
        }
        await store.close();
      }
    });

    test('writes that fail (database closed underneath) never break the app', () async {
      final db = memoryDb();
      final store = DriftStore(db);
      final c = await boot(store, seed: [story('a'), story('b')]);
      await db.close(); // every write from here on fails
      final deck = c.read(deckProvider.notifier);
      expect(deck.swipe('a', SwipeAction.save), isTrue);
      deck.undo();
      deck.toggleSave(story('b'));
      c.read(settingsProvider.notifier).setDark(true);
      await store.flush(); // the queue still drains
      expect(c.read(deckProvider).saved.map((i) => i.id), ['b']);
      expect(c.read(settingsProvider).themeMode, ThemeMode.dark);
    });

    test('bad saved settings fall back to defaults', () async {
      final c = ProviderContainer(
        overrides: [
          snapshotProvider.overrideWithValue(
            const StoreSnapshot(
              prefs: {kPrefTheme: 'purple', kPrefExplore: '9000', kPrefDisabled: 'not json', kPrefTextSize: 'huge'},
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      final s = c.read(settingsProvider);
      expect(s.themeMode, ThemeMode.system);
      expect(s.explorePercent, 40); // clamped
      expect(s.disabledSources, isEmpty);
      expect(s.textSize, TextSize.m);
    });
  });
}
