import 'package:flutter/foundation.dart';

enum ItemKind { news, hn }

@immutable
class FeedItem {
  const FeedItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.source,
    required this.url,
    required this.publishedAt,
    this.summary,
    this.category,
    this.imageUrl,
  });

  final String id;
  final ItemKind kind;
  final String title;
  final String source;
  final String url;
  final DateTime publishedAt;
  final String? summary;
  final String? category;
  final String? imageUrl;

  bool get isHN => kind == ItemKind.hn;

  /// Features the taste model learns from.
  List<String> get features => [if (isHN) 'kind:hn' else if (category != null) 'cat:$category', 'src:$source'];

  String ageLabel([DateTime? now]) {
    final d = (now ?? DateTime.now()).difference(publishedAt);
    if (d.inMinutes < 60) return '${d.inMinutes.clamp(1, 59)}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  @override
  bool operator ==(Object other) => other is FeedItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
