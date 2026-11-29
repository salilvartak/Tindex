import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tindex/domain/app_state.dart';
import 'package:tindex/domain/deck_controller.dart';
import 'package:tindex/domain/feed_item.dart';
import 'package:tindex/domain/ranker.dart';

final _now = DateTime.utc(2026, 11, 29, 12);

FeedItem story(
  String id, {
  String category = 'World',
  String feed = 'BBC News',
  double hoursOld = 1,
  bool hn = false,
}) => FeedItem(
  id: id,
  kind: hn ? ItemKind.hn : ItemKind.news,
  title: 'Story $id',
  feed: feed,
  source: feed,
  url: 'https://example.com/$id',
  publishedAt: _now.subtract(Duration(minutes: (hoursOld * 60).round())),
  category: hn ? null : category,
);

List<String> ids(Iterable<FeedItem> items) => [for (final i in items) i.id];

List<FeedItem> rankIt(List<FeedItem> s, {Map<String, double> taste = const {}, int explore = 0, int seed = 1}) =>
    rank(s, taste: taste, explorePercent: explore, seed: seed, now: _now);

void main() {
  group('scoring', () {
    test('a liked topic rises above a topic you have not touched', () {
      final tech = story('tech', category: 'Tech'), world = story('world');
      expect(ids(rankIt([world, tech], taste: {'cat:Tech': 2})), ['tech', 'world']);
    });

    test('a skipped topic sinks below untouched ones', () {
      final sport = story('sport', category: 'Sports'), world = story('world');
      expect(ids(rankIt([sport, world], taste: {'cat:Sports': -3})), ['world', 'sport']);
    });

    test('with no taste yet, newer stories come first', () {
      final old = story('old', hoursOld: 20), fresh = story('fresh', hoursOld: 1), mid = story('mid', hoursOld: 8);
      expect(ids(rankIt([old, fresh, mid])), ['fresh', 'mid', 'old']);
    });

    test('a strong liking beats a recent story, a mild one does not', () {
      final fresh = story('fresh', hoursOld: 0.5), liked = story('liked', category: 'Tech', hoursOld: 20);
      expect(ids(rankIt([fresh, liked], taste: {'cat:Tech': 4})), ['liked', 'fresh']);
      expect(ids(rankIt([fresh, liked], taste: {'cat:Tech': 0.5})), ['fresh', 'liked']);
    });

    test('the publisher counts, but less than the topic', () {
      final a = story('a', category: 'Tech', feed: 'X'), b = story('b', category: 'World', feed: 'Y');
      // a topic like beats a source like of the same size
      expect(ids(rankIt([b, a], taste: {'cat:Tech': 1, 'src:Y': 1})), ['a', 'b']);
      // but a strong source preference still moves things
      expect(ids(rankIt([a, b], taste: {'src:Y': 5})), ['b', 'a']);
    });

    test('Hacker News is learned as its own kind', () {
      final hn = story('hn', hn: true, feed: 'Hacker News'), news = story('news');
      expect(ids(rankIt([news, hn], taste: {'kind:hn': 3})), ['hn', 'news']);
      expect(ids(rankIt([hn, news], taste: {'kind:hn': -3})), ['news', 'hn']);
    });

    test('a huge pile of likes does not overflow or hide everything else', () {
      final big = story('big', category: 'Tech'), small = story('small', category: 'World');
      expect(ids(rankIt([small, big], taste: {'cat:Tech': 1e9})), ['big', 'small']);
      expect(affinity(big, {'cat:Tech': 1e9}), lessThanOrEqualTo(3.0));
      expect(affinity(big, {'cat:Tech': -1e9}), greaterThanOrEqualTo(-3.0));
    });
  });

  group('order is stable', () {
    final pool = [
      for (var i = 0; i < 60; i++)
        story('s$i', category: ['Tech', 'World', 'Sports', 'Science'][i % 4], hoursOld: (i * 7 % 30).toDouble()),
    ];
    final taste = {'cat:Tech': 2.0, 'cat:Sports': -2.0};

    test('ranking twice gives the same answer (safe to call after every swipe)', () {
      final once = rankIt(pool, taste: taste, explore: 20);
      expect(ids(rankIt(once, taste: taste, explore: 20)), ids(once));
    });

    test('the answer does not depend on the order the stories arrived in', () {
      final shuffled = [...pool]..shuffle(Random(7));
      expect(ids(rankIt(shuffled, taste: taste, explore: 20)), ids(rankIt(pool, taste: taste, explore: 20)));
    });

    test('nothing is lost or duplicated', () {
      final out = rankIt(pool, taste: taste, explore: 40);
      expect(out, hasLength(pool.length));
      expect(ids(out).toSet(), ids(pool).toSet());
    });

    test('0, 1 or 2 stories are fine', () {
      expect(rankIt([]), isEmpty);
      expect(ids(rankIt([story('a')])), ['a']);
      expect(ids(rankIt([story('a'), story('b', hoursOld: 5)])), ['a', 'b']);
    });
  });

  group('Surprise me', () {
    // 80 stories in 4 topics, user loves Tech.
    final pool = [
      for (var i = 0; i < 80; i++) story('s$i', category: ['Tech', 'World', 'Sports', 'Science'][i % 4], hoursOld: 2),
    ];
    final taste = {'cat:Tech': 4.0};

    test('at 0% the order is purely by score: all liked Tech first', () {
      final out = rankIt(pool, taste: taste);
      expect(out.take(20).every((i) => i.category == 'Tech'), isTrue);
    });

    test('at 20% about a fifth of the stories are surprises, spread through the list', () {
      final out = rankIt(pool, taste: taste, explore: 20);
      final head = out.take(20).toList(); // would be 100% Tech with no surprises
      final surprises = head.where((i) => i.category != 'Tech').length;
      expect(surprises, inInclusiveRange(1, 8));
      // not clumped: the non-Tech stories in the first 20 are never all adjacent
      final positions = [
        for (var i = 0; i < head.length; i++)
          if (head[i].category != 'Tech') i,
      ];
      expect(positions.last - positions.first, greaterThan(positions.length));
    });

    test('a topic you love is never treated as a surprise', () {
      final out = rankIt(pool, taste: taste, explore: 40);
      // every Tech story is exploited, so they all keep their score order relative to each other
      final tech = out.where((i) => i.category == 'Tech').toList();
      expect(ids(tech), ids(rankIt(pool, taste: taste).where((i) => i.category == 'Tech')));
    });

    test('a different seed picks different surprises, the same seed picks the same', () {
      final a = ids(rankIt(pool, taste: taste, explore: 25, seed: 1));
      expect(ids(rankIt(pool, taste: taste, explore: 25, seed: 1)), a);
      expect(ids(rankIt(pool, taste: taste, explore: 25, seed: 2)), isNot(a));
    });

    test('with nothing learned yet, surprises still mix in without losing anything', () {
      final out = rankIt(pool, explore: 30);
      expect(ids(out).toSet(), ids(pool).toSet());
    });
  });

  group('inside the deck', () {
    ProviderContainer deckWith(List<FeedItem> seed, {Map<String, double> taste = const {}, int explore = 0}) {
      final c = ProviderContainer(
        overrides: [seedItemsProvider.overrideWithValue(seed), rankSeedProvider.overrideWithValue(3)],
      );
      addTearDown(c.dispose);
      c.read(settingsProvider.notifier).setExplore(explore);
      if (taste.isNotEmpty) {
        // learn it the real way: through swipes on throw-away cards would move the deck; seed directly instead
        c.read(deckProvider.notifier).seedTopics([for (final k in taste.keys) k.substring(4)]);
      }
      return c;
    }

    List<FeedItem> pool(int n) => [
      for (var i = 0; i < n; i++) story('s$i', category: ['World', 'Tech', 'Sports'][i % 3], hoursOld: 1.0 + i * 0.01),
    ];

    test('liking a topic pulls more of it forward, but not into the first three unseen cards', () {
      final seed = pool(30);
      final c = deckWith(seed);
      final deck = c.read(deckProvider.notifier);
      // like four Tech stories in a row
      var liked = 0;
      while (liked < 4) {
        final top = c.read(deckProvider).current!;
        deck.swipe(top.id, top.category == 'Tech' ? SwipeAction.like : SwipeAction.skip);
        if (top.category == 'Tech') liked++;
      }
      final s = c.read(deckProvider);
      final tail = s.items.skip(s.index + kLockedCards).toList();
      final firstOther = tail.indexWhere((i) => i.category != 'Tech');
      expect(firstOther, greaterThan(0), reason: 'the unseen tail should start with the liked topic');
      expect(
        tail.skip(firstOther).any((i) => i.category == 'Tech'),
        isFalse,
        reason: 'every remaining liked-topic story comes before any other topic',
      );
      expect(
        ids(s.items.take(s.index)),
        ids(s.history.map((r) => r.item)),
        reason: 'the cards that were swiped are exactly the history, in order',
      );
    });

    test('undo after ranking brings back the same card and restores the old order', () {
      final c = deckWith(pool(30));
      final deck = c.read(deckProvider.notifier);
      deck.rerank(); // the starting order is arrival order; rank it once
      final first = ids(c.read(deckProvider).items);
      final top = c.read(deckProvider).current!;
      deck.swipe(top.id, SwipeAction.like);
      expect(deck.undo()!.id, top.id);
      expect(c.read(deckProvider).current!.id, top.id);
      expect(ids(c.read(deckProvider).items), first);
    });

    test('turning ranking off keeps arrival order', () {
      final seed = pool(12);
      final c = ProviderContainer(
        overrides: [seedItemsProvider.overrideWithValue(seed), rankingEnabledProvider.overrideWithValue(false)],
      );
      addTearDown(c.dispose);
      final deck = c.read(deckProvider.notifier);
      deck.swipe('s0', SwipeAction.like);
      deck.swipe('s1', SwipeAction.like);
      expect(ids(c.read(deckProvider).items), ids(seed));
    });

    test('changing Surprise me re-ranks the unseen stories', () {
      final c = deckWith(pool(60), taste: {'cat:Tech': 1.0, 'cat:World': 1.0}); // Sports is the untouched topic
      c.read(deckProvider.notifier).seedTopics(['Tech', 'Tech', 'Tech']); // Tech clearly preferred
      c.read(deckProvider.notifier).rerank(now: DateTime.now());
      String sportsCount() =>
          '${c.read(deckProvider).items.skip(3).take(30).where((i) => i.category == 'Sports').length}';
      final low = sportsCount();
      c.read(settingsProvider.notifier).setExplore(40);
      c.read(deckProvider.notifier).rerank();
      expect(sportsCount(), isNot(low), reason: 'raising Surprise me must change what is next');
    });

    test('random swipes, undos and new stories: shown cards never move, nothing is lost or doubled', () {
      for (final seedValue in [1, 2, 3, 4, 5, 6]) {
        final rnd = Random(seedValue);
        final c = ProviderContainer(
          overrides: [seedItemsProvider.overrideWithValue(pool(25)), rankSeedProvider.overrideWithValue(seedValue)],
        );
        addTearDown(c.dispose);
        c.read(settingsProvider.notifier).setExplore(rnd.nextInt(41));
        final deck = c.read(deckProvider.notifier);
        var nextNew = 0;

        for (var step = 0; step < 250; step++) {
          final before = c.read(deckProvider);
          switch (rnd.nextInt(8)) {
            case 0 || 1 || 2 || 3:
              final top = before.current;
              if (top != null) deck.swipe(top.id, SwipeAction.values[rnd.nextInt(3)]);
            case 4 || 5:
              deck.undo();
            case 6:
              deck.appendFresh([
                for (var i = 0; i < 1 + rnd.nextInt(4); i++)
                  story(
                    'n${nextNew++}',
                    category: ['Tech', 'Sports', 'Science'][rnd.nextInt(3)],
                    hoursOld: rnd.nextDouble() * 10,
                  ),
              ]);
            default:
              deck.rerank(now: DateTime.now().add(Duration(minutes: rnd.nextInt(600))));
          }
          final after = c.read(deckProvider);

          // 1. nothing before the lock window moved
          final stable = min(before.index, after.index) + kLockedCards;
          final limit = min(stable, min(before.items.length, after.items.length));
          expect(ids(after.items.take(limit)), ids(before.items.take(limit)), reason: 'seed $seedValue step $step');
          // 2. no duplicates
          expect(
            ids(after.items).toSet().length,
            after.items.length,
            reason: 'duplicate at seed $seedValue step $step',
          );
          // 3. nothing disappeared (only appendFresh adds)
          expect(
            ids(before.items).toSet().difference(ids(after.items).toSet()),
            isEmpty,
            reason: 'lost a story, seed $seedValue step $step',
          );
          // 4. the top card is always the one the history says is next
          if (after.current != null) expect(after.history.any((r) => r.item.id == after.current!.id), isFalse);
        }
      }
    });
  });
}
