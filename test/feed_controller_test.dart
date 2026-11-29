import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tindex/core/sample_data.dart';
import 'package:tindex/data/feed_cache.dart';
import 'package:tindex/data/feed_repository.dart';
import 'package:tindex/data/providers.dart';
import 'package:tindex/data/sources.dart';
import 'package:tindex/domain/app_state.dart';
import 'package:tindex/domain/deck_controller.dart';
import 'package:tindex/domain/feed_controller.dart';
import 'package:tindex/domain/feed_item.dart';

FeedItem story(String id, {String feed = 'BBC News', String? title}) => FeedItem(
  id: id,
  kind: ItemKind.news,
  title: title ?? 'Story $id',
  feed: feed,
  source: feed,
  url: 'https://example.com/$id',
  publishedAt: DateTime.now(),
  category: 'World',
);

/// A repository whose every fetch waits until the test finishes it.
class ControlledRepo extends FeedRepository {
  ControlledRepo() : super(MockClient((_) async => http.Response('', 500)));

  final calls = <Completer<FetchResult>>[];
  final requestedSources = <List<String>>[];

  @override
  Future<FetchResult> fetchAll(List<FeedSource> sources, {DateTime? now}) {
    requestedSources.add([for (final s in sources) s.name]);
    final c = Completer<FetchResult>();
    calls.add(c);
    return c.future;
  }

  void finish(int call, List<FeedItem> items, {Map<String, String> errors = const {}}) =>
      calls[call].complete(FetchResult(items, errors));
}

/// A cache whose read waits until the test releases it.
class SlowCache implements FeedCache {
  SlowCache(this.stored);
  final List<FeedItem> stored;
  final gate = Completer<void>();
  final writes = <List<FeedItem>>[];

  @override
  Future<List<FeedItem>> read() async {
    await gate.future;
    return stored;
  }

  @override
  Future<void> write(List<FeedItem> items) async => writes.add(items);
}

void main() {
  late ProviderContainer container;
  late ControlledRepo repo;

  DeckState deck() => container.read(deckProvider);
  FeedController feed() => container.read(feedProvider.notifier);

  ProviderContainer make({List<FeedItem> seed = const [], FeedCache? cache}) {
    repo = ControlledRepo();
    final c = ProviderContainer(
      overrides: [
        seedItemsProvider.overrideWithValue(seed),
        feedRepositoryProvider.overrideWithValue(repo),
        feedCacheProvider.overrideWithValue(cache ?? MemoryFeedCache()),
      ],
    );
    addTearDown(c.dispose);
    container = c;
    c.read(feedProvider); // starts the first fetch
    return c;
  }

  test('a slow old fetch finishing last cannot overwrite a newer one', () async {
    make();
    await pumpEventQueue();
    expect(repo.calls, hasLength(1)); // start-up fetch (#0)

    unawaited(feed().refresh(force: true)); // newer fetch (#1)
    await pumpEventQueue();
    expect(repo.calls, hasLength(2));

    repo.finish(1, [story('new1'), story('new2')]); // newer finishes first
    await pumpEventQueue();
    repo.finish(0, [story('old1'), story('old2')]); // older arrives late
    await pumpEventQueue();

    expect(deck().items.map((i) => i.id), ['new1', 'new2']);
    expect(container.read(feedProvider).loading, isFalse);
  });

  test('an old fetch that finishes first is ignored too (newest one wins)', () async {
    make();
    await pumpEventQueue();
    unawaited(feed().refresh(force: true));
    await pumpEventQueue();

    repo.finish(0, [story('old1')]);
    await pumpEventQueue();
    expect(deck().items, isEmpty);
    expect(container.read(feedProvider).loading, isTrue); // still waiting for the newer one

    repo.finish(1, [story('new1')]);
    await pumpEventQueue();
    expect(deck().items.map((i) => i.id), ['new1']);
    expect(container.read(feedProvider).loading, isFalse);
  });

  test('new stories join the unseen part; the top card, the next two and the history do not move', () async {
    make(seed: sampleItems());
    await pumpEventQueue();
    final notifier = container.read(deckProvider.notifier);
    notifier.swipe('s1', SwipeAction.like);
    final topBefore = deck().current!.id;

    repo.finish(0, [story('n1'), story('n2'), sampleItems()[2]]); // one duplicate of s3
    await pumpEventQueue();

    expect(deck().current!.id, topBefore);
    expect(deck().index, 1);
    expect(deck().history, hasLength(1));
    // Swiped card plus the top card and the two behind it keep their places...
    expect(deck().items.take(4).map((i) => i.id), ['s1', 's2', 's3', 's4']);
    // ...and everything after them is the old unseen stories plus the new ones, in ranked order.
    expect(deck().items.skip(4).map((i) => i.id), unorderedEquals(['s5', 's6', 's7', 'n1', 'n2']));
    notifier.undo(); // undo still lands on the right card
    expect(deck().current!.id, 's1');
  });

  test('stories already swiped never come back after a refresh', () async {
    make(seed: [story('a'), story('b')]);
    await pumpEventQueue();
    final notifier = container.read(deckProvider.notifier);
    notifier.swipe('a', SwipeAction.skip);
    repo.finish(0, [story('a'), story('b'), story('c')]);
    await pumpEventQueue();
    expect(deck().items.map((i) => i.id), ['a', 'b', 'c']);
    expect(deck().current!.id, 'b');
  });

  test('cached stories that arrive after fresh ones are ignored', () async {
    final cache = SlowCache([story('old1'), story('old2')]);
    make(cache: cache);
    await pumpEventQueue();

    repo.finish(0, [story('fresh1')]);
    await pumpEventQueue();
    cache.gate.complete(); // cache read finishes last
    await pumpEventQueue();

    expect(deck().items.map((i) => i.id), ['fresh1']);
  });

  test('cached stories show right away while the network is still loading', () async {
    final cache = SlowCache([story('cached1'), story('cached2')]);
    make(cache: cache);
    await pumpEventQueue();
    cache.gate.complete();
    await pumpEventQueue();

    expect(deck().items.map((i) => i.id), ['cached1', 'cached2']);
    expect(container.read(feedProvider).loading, isTrue);

    repo.finish(0, [story('cached2'), story('fresh1')]);
    await pumpEventQueue();
    expect(deck().items.map((i) => i.id), ['cached1', 'cached2', 'fresh1']); // no duplicate
  });

  test('a fetch finishing after the app is closed does nothing and does not throw', () async {
    make();
    await pumpEventQueue();
    container.dispose();
    repo.finish(0, [story('late')]);
    await pumpEventQueue();
    // Reaching here without an unhandled error is the assertion.
  });

  test('a second refresh while one is running is ignored (no pile-up)', () async {
    make();
    await pumpEventQueue();
    await feed().refresh();
    await feed().refresh();
    await feed().refresh();
    expect(repo.calls, hasLength(1));
  });

  test('turning a source off removes its unseen cards but keeps the one on top', () async {
    make(
      seed: [
        story('a1'),
        story('b1', feed: 'NPR'),
        story('a2'),
        story('b2', feed: 'NPR'),
      ],
    );
    await pumpEventQueue();
    container.read(deckProvider.notifier).swipe('a1', SwipeAction.like);
    // top is now b1 (NPR)

    container.read(settingsProvider.notifier).toggleSource('NPR');
    await pumpEventQueue();

    expect(deck().current!.id, 'b1'); // on top: never pulled out from under the user
    expect(deck().items.map((i) => i.id), ['a1', 'b1', 'a2']);
  });

  test('a source switched off mid-fetch does not sneak back in', () async {
    make();
    await pumpEventQueue();
    container.read(settingsProvider.notifier).toggleSource('NPR');
    repo.finish(0, [story('a1'), story('b1', feed: 'NPR')]);
    await pumpEventQueue();
    expect(deck().items.map((i) => i.id), ['a1']);
  });

  test('turning a source on fetches again and the old fetch is dropped', () async {
    make();
    container.read(settingsProvider.notifier).toggleSource('NPR'); // off
    await pumpEventQueue();
    expect(repo.requestedSources.first, isNot(contains('NPR')));

    container.read(settingsProvider.notifier).toggleSource('NPR'); // on again
    await pumpEventQueue();
    expect(repo.calls, hasLength(2));
    expect(repo.requestedSources.last, contains('NPR'));

    repo.finish(0, [story('stale')]); // first fetch (without NPR) lands late
    repo.finish(1, [story('npr1', feed: 'NPR')]);
    await pumpEventQueue();
    expect(deck().items.map((i) => i.id), ['npr1']);
  });

  test('running low only tops up once within the minimum gap', () async {
    make(seed: sampleItems()); // 7 cards: already below the top-up level
    await pumpEventQueue();
    repo.finish(0, []); // start-up fetch done, found nothing new
    await pumpEventQueue();

    final notifier = container.read(deckProvider.notifier);
    for (final id in ['s1', 's2', 's3', 's4']) {
      notifier.swipe(id, SwipeAction.skip);
      await pumpEventQueue();
    }
    expect(repo.calls, hasLength(1)); // swiping fast does not hammer the network
  });

  test('all sources failing is reported, and the deck stays empty', () async {
    make();
    await pumpEventQueue();
    repo.finish(0, const [], errors: {'BBC News': 'HTTP 500'});
    await pumpEventQueue();
    final s = container.read(feedProvider);
    expect(s.loadedOnce, isTrue);
    expect(s.loading, isFalse);
    expect(s.errors, {'BBC News': 'HTTP 500'});
    expect(deck().items, isEmpty);
  });

  test('fresh stories are written to the cache, newest first, without losing older ones', () async {
    final cache = MemoryFeedCache([story('older')]);
    make(cache: cache);
    await pumpEventQueue();
    repo.finish(0, [story('n1'), story('n2')]);
    await pumpEventQueue();
    expect((await cache.read()).map((i) => i.id), ['n1', 'n2', 'older']);
  });
}
