import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

enum ItemKind { news, hn }

@immutable
class FeedItem {
  const FeedItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.feed,
    required this.source,
    required this.url,
    required this.publishedAt,
    this.summary,
    this.category,
    this.imageUrl,
    this.discussionUrl,
  });

  final String id;
  final ItemKind kind;
  final String title;

  /// Which configured feed it came from (e.g. "BBC News"). Used to turn sources on and off.
  final String feed;

  /// Label shown on the card. Same as [feed] for news, the site's domain for Hacker News.
  final String source;
  final String url;
  final DateTime publishedAt;
  final String? summary;
  final String? category;
  final String? imageUrl;
  final String? discussionUrl;

  bool get isHN => kind == ItemKind.hn;

  /// Features the taste model learns from.
  List<String> get features => [if (isHN) 'kind:hn' else if (category != null) 'cat:$category', 'src:$feed'];

  String ageLabel([DateTime? now]) {
    final d = (now ?? DateTime.now()).difference(publishedAt);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  /// Same article reached through different tracking links gets the same key.
  static String normalizeUrl(String url) {
    final u = Uri.tryParse(url.trim());
    if (u == null || u.host.isEmpty) return url.trim().toLowerCase();
    final host = u.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    var path = u.path;
    while (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    // Hacker News discussion links are identified by their query string.
    final query = host == 'news.ycombinator.com' && u.query.isNotEmpty ? '?${u.query}' : '';
    return '$host$path$query';
  }

  static String idFor(String url) => sha1.convert(utf8.encode(normalizeUrl(url))).toString().substring(0, 16);

  static String normalizeTitle(String title) => title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'feed': feed,
    'source': source,
    'url': url,
    'publishedAt': publishedAt.toUtc().toIso8601String(),
    'summary': summary,
    'category': category,
    'imageUrl': imageUrl,
    'discussionUrl': discussionUrl,
  };

  factory FeedItem.fromJson(Map<String, Object?> j) => FeedItem(
    id: j['id']! as String,
    kind: ItemKind.values.byName(j['kind']! as String),
    title: j['title']! as String,
    feed: j['feed']! as String,
    source: j['source']! as String,
    url: j['url']! as String,
    publishedAt: DateTime.parse(j['publishedAt']! as String),
    summary: j['summary'] as String?,
    category: j['category'] as String?,
    imageUrl: j['imageUrl'] as String?,
    discussionUrl: j['discussionUrl'] as String?,
  );

  @override
  bool operator ==(Object other) => other is FeedItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
