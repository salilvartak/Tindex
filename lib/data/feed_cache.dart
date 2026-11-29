import 'dart:convert';
import 'dart:io';

import '../domain/feed_item.dart';

/// Keeps the last fetched stories so the app opens instantly and works offline.
abstract class FeedCache {
  Future<List<FeedItem>> read();
  Future<void> write(List<FeedItem> items);
}

class FileFeedCache implements FeedCache {
  FileFeedCache(this._dir, {this.maxItems = 150});

  final Future<Directory> Function() _dir;
  final int maxItems;

  Future<File> _file() async => File('${(await _dir()).path}/feed_cache.json');

  /// A missing or damaged cache is just an empty cache.
  @override
  Future<List<FeedItem>> read() async {
    try {
      final f = await _file();
      if (!await f.exists()) return const [];
      final j = jsonDecode(await f.readAsString()) as Map<String, Object?>;
      return [for (final e in (j['items']! as List)) FeedItem.fromJson((e as Map).cast<String, Object?>())];
    } catch (_) {
      return const [];
    }
  }

  /// Writes to a temporary file and renames it, so a crash mid-write can't
  /// leave a half-written cache behind.
  @override
  Future<void> write(List<FeedItem> items) async {
    try {
      final f = await _file();
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'savedAt': DateTime.now().toUtc().toIso8601String(),
          'items': [for (final i in items.take(maxItems)) i.toJson()],
        }),
      );
      await tmp.rename(f.path);
    } catch (_) {
      // Caching is a convenience; never let it break the app.
    }
  }
}

class MemoryFeedCache implements FeedCache {
  MemoryFeedCache([List<FeedItem> initial = const []]) : _items = [...initial];
  List<FeedItem> _items;

  @override
  Future<List<FeedItem>> read() async => _items;

  @override
  Future<void> write(List<FeedItem> items) async => _items = [...items];
}
