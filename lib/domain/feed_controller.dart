import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/feed_repository.dart';
import '../data/providers.dart';
import '../data/sources.dart';
import 'app_state.dart';
import 'deck_controller.dart';
import 'feed_item.dart';

/// Fetch again in the background when fewer than this many cards are left.
const kTopUpBelow = 10;

/// But not more often than this (a failed or empty fetch counts too).
const kMinRefreshGap = Duration(minutes: 2);

@immutable
class FeedState {
  const FeedState({this.loading = false, this.loadedOnce = false, this.errors = const {}, this.lastUpdated});

  /// A fetch is in flight.
  final bool loading;

  /// At least one fetch has finished (successfully or not).
  final bool loadedOnce;

  /// Source name → short reason, from the last finished fetch.
  final Map<String, String> errors;
  final DateTime? lastUpdated;

  FeedState copyWith({bool? loading, bool? loadedOnce, Map<String, String>? errors, DateTime? lastUpdated}) =>
      FeedState(
        loading: loading ?? this.loading,
        loadedOnce: loadedOnce ?? this.loadedOnce,
        errors: errors ?? this.errors,
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );
}

/// Fetches stories and feeds them into the deck.
///
/// Race-condition rules:
/// * Every fetch gets a number. When one finishes it only counts if it is still
///   the newest one started, so a slow older fetch can never overwrite or
///   re-add anything after a newer one.
/// * Results are filtered against the sources that are on *now*, not when the
///   fetch started, so switching a source off mid-fetch can't bring it back.
/// * Cached stories are shown at start-up only if no fresh fetch has landed
///   yet; a late cache read can't put old stories behind new ones.
/// * Stories only join the end of the deck ([DeckNotifier.appendFresh]), so the
///   card under your finger never changes.
/// * Nothing touches state after the provider is disposed (`ref.mounted`).
/// * Cache writes are queued one after another, never overlapping.
class FeedController extends Notifier<FeedState> {
  int _gen = 0;
  bool _freshApplied = false;
  DateTime? _lastAttempt;
  Future<void> _cacheWrites = Future.value();
  List<FeedItem> _cacheItems = const [];

  @override
  FeedState build() {
    ref.listen(deckProvider.select((d) => d.remaining), (_, remaining) {
      if (remaining < kTopUpBelow) topUp();
    });
    ref.listen(settingsProvider.select((s) => s.disabledSources), _onSourcesChanged);
    ref.listen(settingsProvider.select((s) => s.explorePercent), (_, _) => ref.read(deckProvider.notifier).rerank());
    Future.microtask(_start);
    return const FeedState();
  }

  Set<String> get _disabled => ref.read(settingsProvider).disabledSources;
  List<FeedSource> get _enabledSources => [
    for (final s in kFeedSources)
      if (!_disabled.contains(s.name)) s,
  ];

  Future<void> _start() async {
    if (!ref.mounted) return;
    unawaited(_showCached());
    await refresh();
  }

  Future<void> _showCached() async {
    final cached = await ref.read(feedCacheProvider).read();
    if (!ref.mounted || _freshApplied || cached.isEmpty) return;
    _cacheItems = cached;
    ref.read(deckProvider.notifier).appendFresh(cached.where((i) => !_disabled.contains(i.feed)));
  }

  /// Fetches every enabled source. If a fetch is already running this does
  /// nothing, unless [force] is set (the sources changed), which starts a new
  /// one and makes the old one's result be ignored.
  Future<void> refresh({bool force = false}) async {
    if (!ref.mounted) return;
    if (state.loading && !force) return;
    final gen = ++_gen;
    _lastAttempt = DateTime.now();
    state = state.copyWith(loading: true);

    FetchResult result;
    try {
      result = await ref.read(feedRepositoryProvider).fetchAll(_enabledSources);
    } catch (e) {
      result = FetchResult(const [], {'All sources': 'Failed ($e)'});
    }

    // Disposed, or a newer fetch has started since: this result is stale.
    if (!ref.mounted || gen != _gen) return;

    final disabled = _disabled;
    final items = result.items.where((i) => !disabled.contains(i.feed)).toList();
    ref.read(deckProvider.notifier).appendFresh(items);
    if (result.errors.length < _enabledSources.length || items.isNotEmpty) _freshApplied = true;
    if (items.isNotEmpty) _saveToCache(items);
    state = state.copyWith(
      loading: false,
      loadedOnce: true,
      errors: result.errors,
      lastUpdated: items.isNotEmpty ? DateTime.now() : null,
    );
  }

  /// Background refresh when the deck is running low. Cheap to call often.
  void topUp() {
    if (!ref.mounted || state.loading) return;
    final last = _lastAttempt;
    if (last != null && DateTime.now().difference(last) < kMinRefreshGap) return;
    unawaited(refresh());
  }

  void _onSourcesChanged(Set<String>? previous, Set<String> next) {
    final deck = ref.read(deckProvider.notifier);
    deck.removeUpcoming((i) => next.contains(i.feed));
    final turnedOn = (previous ?? const <String>{}).difference(next);
    if (turnedOn.isNotEmpty) unawaited(refresh(force: true));
  }

  /// Keeps the newest stories (this fetch first, then older cached ones) for the next launch.
  void _saveToCache(List<FeedItem> fresh) {
    final ids = {for (final i in fresh) i.id};
    _cacheItems = [...fresh, ..._cacheItems.where((i) => !ids.contains(i.id))].take(150).toList();
    final snapshot = _cacheItems;
    final cache = ref.read(feedCacheProvider);
    _cacheWrites = _cacheWrites.then((_) => cache.write(snapshot));
  }
}

final feedProvider = NotifierProvider<FeedController, FeedState>(FeedController.new);
