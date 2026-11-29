import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'feed_cache.dart';
import 'feed_repository.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final feedCacheProvider = Provider<FeedCache>((ref) => FileFeedCache(getApplicationSupportDirectory));

final feedRepositoryProvider = Provider<FeedRepository>((ref) => FeedRepository(ref.watch(httpClientProvider)));
