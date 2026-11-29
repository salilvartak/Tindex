// Fetches the real feeds. Off by default so normal test runs never need a network:
//
//   TINDEX_LIVE=1 flutter test test/live_smoke_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tindex/data/feed_repository.dart';
import 'package:tindex/data/sources.dart';

void main() {
  final live = Platform.environment['TINDEX_LIVE'] == '1';

  test(
    'real feeds produce a sensible merged deck',
    () async {
      HttpOverrides.global = null; // flutter_test blocks real HTTP unless this is cleared
      final client = http.Client();
      addTearDown(client.close);

      final result = await FeedRepository(client).fetchAll(kFeedSources);

      // ignore: avoid_print
      print('stories: ${result.items.length}   failed sources: ${result.errors}');
      final byFeed = <String, int>{};
      for (final i in result.items) {
        byFeed[i.feed] = (byFeed[i.feed] ?? 0) + 1;
      }
      // ignore: avoid_print
      print('per source: $byFeed');
      // ignore: avoid_print
      print('with image: ${result.items.where((i) => i.imageUrl != null).length}');
      // ignore: avoid_print
      print(
        'topics: ${{for (final t in result.items.map((i) => i.category)) t: result.items.where((i) => i.category == t).length}}',
      );
      for (final i in result.items.take(14)) {
        // ignore: avoid_print
        print('  [${i.feed} · ${i.category}] ${i.title}  (${i.ageLabel()})${i.imageUrl == null ? '' : '  📷'}');
      }

      expect(result.items, isNotEmpty);
      expect(result.items.map((i) => i.id).toSet(), hasLength(result.items.length), reason: 'no duplicates');
      expect(result.items.every((i) => i.url.startsWith('http')), isTrue);
    },
    skip: live ? false : 'set TINDEX_LIVE=1 to run',
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
