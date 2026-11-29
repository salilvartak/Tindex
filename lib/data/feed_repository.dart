import 'package:http/http.dart' as http;

import '../domain/feed_item.dart';
import 'feed_parser.dart';
import 'hn_service.dart';
import 'http_util.dart';
import 'sources.dart';

class FetchResult {
  const FetchResult(this.items, this.errors);

  /// Deduplicated and interleaved across sources.
  final List<FeedItem> items;

  /// Source name → short reason, for sources that failed. Others still deliver.
  final Map<String, String> errors;

  bool get allFailed => items.isEmpty && errors.isNotEmpty;
}

class FeedRepository {
  FeedRepository(this._client, {this.timeout = const Duration(seconds: 12), this.maxAge = const Duration(days: 7)})
    : _hn = HnService(_client, timeout: timeout);

  final http.Client _client;
  final HnService _hn;
  final Duration timeout;

  /// RSS stories older than this are dropped. Hacker News is ranked, not dated, so it's exempt.
  final Duration maxAge;

  /// Fetches every source at the same time. One slow or broken source never
  /// blocks or fails the others.
  Future<FetchResult> fetchAll(List<FeedSource> sources, {DateTime? now}) async {
    final clock = now ?? DateTime.now();
    final results = await Future.wait(sources.map((s) => _one(s, clock)));
    final errors = <String, String>{};
    final perSource = <List<FeedItem>>[];
    for (final (source, items, error) in results) {
      if (error != null) errors[source.name] = error;
      perSource.add(items);
    }
    return FetchResult(merge(perSource), errors);
  }

  Future<(FeedSource, List<FeedItem>, String?)> _one(FeedSource source, DateTime now) async {
    try {
      final List<FeedItem> items;
      switch (source.type) {
        case SourceType.hn:
          items = await _hn.top(source, now: now);
        case SourceType.rss:
          final body = await getText(_client, source.url, timeout: timeout);
          items = FeedParser.parse(
            body,
            source: source,
            now: now,
          ).where((i) => now.difference(i.publishedAt) <= maxAge).toList();
      }
      return (source, items, null);
    } on FetchException catch (e) {
      return (source, const <FeedItem>[], e.message);
    } on FormatException catch (e) {
      return (source, const <FeedItem>[], 'Unreadable feed (${e.message})');
    } catch (e) {
      return (source, const <FeedItem>[], 'Failed ($e)');
    }
  }

  /// Newest-first within each source, then taken in turns (one from each source,
  /// repeat) so no single publisher floods the deck. Drops duplicates by id,
  /// link and headline; the first source listed wins.
  static List<FeedItem> merge(List<List<FeedItem>> perSource, {int? limit}) {
    final queues = [
      for (final list in perSource)
        // Hacker News arrives in rank order; keep it. Others newest first.
        if (list.isNotEmpty && list.first.isHN)
          [...list]
        else
          ([...list]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt))),
    ];
    final seenIds = <String>{};
    final seenTitles = <String>{};
    final out = <FeedItem>[];
    var i = 0;
    var progressed = true;
    while (progressed) {
      progressed = false;
      for (final q in queues) {
        if (i >= q.length) continue;
        progressed = true;
        final item = q[i];
        final title = FeedItem.normalizeTitle(item.title);
        if (seenIds.add(item.id) && seenTitles.add(title)) out.add(item);
      }
      i++;
    }
    return limit == null ? out : out.take(limit).toList();
  }
}
