import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tindex/data/feed_cache.dart';
import 'package:tindex/data/feed_repository.dart';
import 'package:tindex/data/hn_service.dart';
import 'package:tindex/data/sources.dart';
import 'package:tindex/domain/feed_item.dart';

final _now = DateTime.utc(2026, 11, 29, 12);

String _rss(String name, List<(String title, String path, DateTime date)> items) =>
    '<rss version="2.0"><channel><title>$name</title>${[for (final (title, path, date) in items) '<item><title>$title</title><link>https://$name.example/$path</link>'
          '<pubDate>${_rfc(date)}</pubDate><description>A description that is long enough to count.</description></item>'].join()}</channel></rss>';

String _rfc(DateTime d) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String two(int n) => n.toString().padLeft(2, '0');
  return '${days[d.weekday - 1]}, ${two(d.day)} ${months[d.month - 1]} ${d.year} ${two(d.hour)}:${two(d.minute)}:00 GMT';
}

FeedSource _src(String name, {SourceType type = SourceType.rss}) =>
    FeedSource(name: name, kindLabel: 'x', url: 'https://$name.example/feed', type: type);

void main() {
  group('FeedRepository', () {
    test('one broken source does not stop the others', () async {
      final client = MockClient((req) async {
        if (req.url.host == 'good.example') {
          return http.Response(_rss('good', [('Good story', 'g1', _now.subtract(const Duration(hours: 1)))]), 200);
        }
        if (req.url.host == 'denied.example') return http.Response('Forbidden', 403);
        if (req.url.host == 'html.example') return http.Response('<HTML><BODY>Access Denied</BODY></HTML>', 200);
        throw http.ClientException('offline');
      });
      final r = await FeedRepository(client)
          .fetchAll([_src('good'), _src('denied'), _src('html'), _src('down')], now: _now);

      expect(r.items.map((i) => i.title), ['Good story']);
      expect(r.errors.keys, unorderedEquals(['denied', 'html', 'down']));
      expect(r.errors['denied'], 'HTTP 403');
      expect(r.allFailed, isFalse);
    });

    test('everything failing is reported as allFailed', () async {
      final r = await FeedRepository(MockClient((_) async => http.Response('no', 500)))
          .fetchAll([_src('a'), _src('b')], now: _now);
      expect(r.items, isEmpty);
      expect(r.allFailed, isTrue);
    });

    test('drops stories older than a week', () async {
      final client = MockClient(
        (_) async => http.Response(
          _rss('a', [
            ('Fresh', 'f', _now.subtract(const Duration(hours: 2))),
            ('Ancient', 'o', _now.subtract(const Duration(days: 30))),
          ]),
          200,
        ),
      );
      final r = await FeedRepository(client).fetchAll([_src('a')], now: _now);
      expect(r.items.map((i) => i.title), ['Fresh']);
    });

    test('takes turns between sources and removes duplicates', () async {
      final t = _now.subtract(const Duration(hours: 1));
      final client = MockClient((req) async {
        final name = req.url.host.split('.').first;
        return http.Response(
          _rss(name, [
            ('$name newest', '1', t),
            ('Same headline everywhere', 'dup', t.subtract(const Duration(minutes: 5))),
            ('$name older', '2', t.subtract(const Duration(hours: 3))),
          ]),
          200,
        );
      });
      final r = await FeedRepository(client).fetchAll([_src('aaa'), _src('bbb')], now: _now);
      final titles = r.items.map((i) => i.title).toList();
      expect(titles.first, 'aaa newest');
      expect(titles[1], 'bbb newest');
      expect(titles.where((t) => t == 'Same headline everywhere'), hasLength(1));
      expect(titles, hasLength(5));
    });

    test('merge keeps Hacker News in rank order', () {
      FeedItem hn(String id, String title) => FeedItem(
        id: id,
        kind: ItemKind.hn,
        title: title,
        feed: 'Hacker News',
        source: 'x.com',
        url: 'https://x.com/$id',
        publishedAt: _now.subtract(Duration(hours: id == 'a' ? 5 : 1)), // rank 1 is older
      );
      final merged = FeedRepository.merge([
        [hn('a', 'Rank one'), hn('b', 'Rank two')],
      ]);
      expect(merged.map((i) => i.title), ['Rank one', 'Rank two']);
    });
  });

  group('HnService', () {
    MockClient hnClient({List<int> ids = const [1, 2, 3, 4], Set<int> failing = const {}}) => MockClient((req) async {
      if (req.url.path.endsWith('topstories.json')) return http.Response(jsonEncode(ids), 200);
      final id = int.parse(RegExp(r'item/(\d+)\.json').firstMatch(req.url.path)!.group(1)!);
      if (failing.contains(id)) return http.Response('boom', 500);
      final story = switch (id) {
        1 => {
          'id': 1,
          'type': 'story',
          'title': 'Show HN: Thing',
          'url': 'https://www.thing.dev/x',
          'time': _now.millisecondsSinceEpoch ~/ 1000 - 3600,
        },
        2 => {'id': 2, 'type': 'story', 'title': 'Ask HN: Anyone?', 'time': _now.millisecondsSinceEpoch ~/ 1000 - 60},
        3 => {'id': 3, 'type': 'job', 'title': 'We are hiring', 'url': 'https://jobs.example/1', 'time': 1},
        _ => {'id': id, 'type': 'story', 'dead': true, 'title': 'Spam', 'url': 'https://spam.example'},
      };
      return http.Response(jsonEncode(story), 200);
    });

    final hn = _src('Hacker News', type: SourceType.hn);

    test('builds cards in rank order, with discussion links and domains', () async {
      final items = await HnService(hnClient()).top(hn, now: _now);
      expect(items.map((i) => i.title), ['Show HN: Thing', 'Ask HN: Anyone?']);
      expect(items[0].source, 'thing.dev');
      expect(items[0].discussionUrl, 'https://news.ycombinator.com/item?id=1');
      expect(items[0].isHN, isTrue);
      // Ask HN has no link: it points at its own discussion page.
      expect(items[1].url, 'https://news.ycombinator.com/item?id=2');
      expect(items[1].source, 'news.ycombinator.com');
    });

    test('a story that fails to load is skipped, not fatal', () async {
      final items = await HnService(hnClient(failing: {1})).top(hn, now: _now);
      expect(items.map((i) => i.title), ['Ask HN: Anyone?']);
    });

    test('losing the ranking itself is an error', () async {
      final client = MockClient((_) async => http.Response('down', 503));
      expect(() => HnService(client).top(hn, now: _now), throwsA(isA<Exception>()));
    });

    test('respects the limit and the number of requests in flight', () async {
      var inFlight = 0, peak = 0;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('topstories.json')) {
          return http.Response(jsonEncode(List.generate(40, (i) => i + 100)), 200);
        }
        inFlight++;
        peak = peak < inFlight ? inFlight : peak;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        inFlight--;
        final id = int.parse(RegExp(r'item/(\d+)\.json').firstMatch(req.url.path)!.group(1)!);
        return http.Response(
          jsonEncode({'id': id, 'type': 'story', 'title': 'S$id', 'url': 'https://s$id.example'}),
          200,
        );
      });
      final items = await HnService(client, concurrency: 4).top(hn, limit: 20, now: _now);
      expect(items, hasLength(20));
      expect(peak, lessThanOrEqualTo(4));
      expect(items.first.title, 'S100'); // order preserved even with parallel fetches
    });
  });

  group('FeedItem JSON and cache', () {
    final item = FeedItem(
      id: 'abc',
      kind: ItemKind.news,
      title: 'T',
      feed: 'F',
      source: 'S',
      url: 'https://e.com/a',
      publishedAt: _now,
      summary: 'sum',
      category: 'Tech',
      imageUrl: 'https://e.com/i.jpg',
    );

    test('round-trips through JSON', () {
      final back = FeedItem.fromJson(jsonDecode(jsonEncode(item.toJson())) as Map<String, Object?>);
      expect(back.toJson(), item.toJson());
    });

    test('memory cache returns what was written', () async {
      final c = MemoryFeedCache();
      await c.write([item]);
      expect((await c.read()).single.id, 'abc');
    });
  });
}
