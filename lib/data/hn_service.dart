import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../domain/feed_item.dart';
import 'http_util.dart';
import 'sources.dart';

/// Hacker News top stories from the official Firebase API.
class HnService {
  HnService(this._client, {this.timeout = const Duration(seconds: 12), this.concurrency = 8});

  final http.Client _client;
  final Duration timeout;
  final int concurrency;

  static const _base = 'https://hacker-news.firebaseio.com/v0';
  static const _discussion = 'https://news.ycombinator.com/item?id=';

  /// Top [limit] stories in ranking order. Individual stories that fail to load
  /// are skipped; if the ranking itself can't be fetched this throws.
  Future<List<FeedItem>> top(FeedSource source, {int limit = 30, DateTime? now}) async {
    final ids = (jsonDecode(await getText(_client, '$_base/topstories.json', timeout: timeout)) as List)
        .whereType<int>()
        .take(limit)
        .toList();

    final slots = List<FeedItem?>.filled(ids.length, null);
    var next = 0;
    Future<void> worker() async {
      while (true) {
        final i = next++; // Dart runs this synchronously, so workers never share an index
        if (i >= ids.length) return;
        try {
          slots[i] = await _item(ids[i], source, now ?? DateTime.now());
        } catch (_) {
          // one bad story shouldn't lose the rest
        }
      }
    }

    await Future.wait(List.generate(math.min(concurrency, ids.length), (_) => worker()));
    return slots.whereType<FeedItem>().toList();
  }

  Future<FeedItem?> _item(int id, FeedSource source, DateTime now) async {
    final j = jsonDecode(await getText(_client, '$_base/item/$id.json', timeout: timeout));
    if (j is! Map) return null;
    if (j['type'] != 'story' || j['dead'] == true || j['deleted'] == true) return null;
    final title = (j['title'] as String?)?.trim();
    if (title == null || title.isEmpty) return null;

    final discussion = '$_discussion$id';
    final rawUrl = j['url'] as String?;
    final url = rawUrl != null && rawUrl.startsWith('http') ? rawUrl : discussion;
    final host = Uri.tryParse(url)?.host.replaceFirst(RegExp(r'^www\.'), '') ?? '';
    final time = j['time'] as int?;
    final published = time == null ? now : DateTime.fromMillisecondsSinceEpoch(time * 1000, isUtc: true);

    return FeedItem(
      id: FeedItem.idFor(url),
      kind: ItemKind.hn,
      title: title,
      feed: source.name,
      source: host.isEmpty ? 'news.ycombinator.com' : host,
      url: url,
      publishedAt: published.isAfter(now) ? now : published,
      discussionUrl: discussion,
    );
  }
}
