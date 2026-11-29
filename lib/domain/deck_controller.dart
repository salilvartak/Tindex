import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/store.dart';
import 'app_state.dart';
import 'feed_item.dart';
import 'ranker.dart';
import 'swipe_action.dart';

export 'swipe_action.dart';

/// Cards the deck starts with. Empty in the app (real stories arrive from the
/// feeds); tests override it with sample cards.
final seedItemsProvider = Provider<List<FeedItem>>((_) => const []);

/// Turn the taste-based ordering off (tests that need a fixed order).
final rankingEnabledProvider = Provider<bool>((_) => true);

/// Decides which stories fill the Surprise-me slots. New every app start, so a
/// different mix each day, but fixed while the app runs (the order doesn't jitter).
final rankSeedProvider = Provider<int>((_) => DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF);

/// The top card and this many after it are never reordered. The next card is
/// drawn underneath the top one, so it must not change while you're swiping.
const kLockedCards = 3;

@immutable
class SwipeRecord {
  const SwipeRecord(this.item, this.action, this.tasteDelta, {required this.wasSavedBefore});
  final FeedItem item;
  final SwipeAction action;
  final Map<String, double> tasteDelta;
  final bool wasSavedBefore;
}

@immutable
class DeckState {
  const DeckState({
    required this.items,
    required this.index,
    required this.history,
    required this.saved,
    required this.taste,
    this.seen = const {},
    this.seenTitles = const {},
  });

  factory DeckState.initial(List<FeedItem> items) =>
      DeckState(items: List.unmodifiable(items), index: 0, history: const [], saved: const [], taste: const {});

  final List<FeedItem> items;
  final int index;

  /// This session's swipes, for undo.
  final List<SwipeRecord> history;

  /// Newest first.
  final List<FeedItem> saved;
  final Map<String, double> taste;

  /// Every story ever swiped (this session and earlier ones): id → action.
  final Map<String, SwipeAction> seen;
  final Set<String> seenTitles;

  FeedItem? get current => index < items.length ? items[index] : null;
  FeedItem? get next => index + 1 < items.length ? items[index + 1] : null;
  int get remaining => items.length - index;
  bool get canUndo => history.isNotEmpty;
  bool isSaved(String id) => saved.any((s) => s.id == id);

  int get swipedCount => seen.length;
  int get likedCount => seen.values.where((a) => a == SwipeAction.like).length;

  DeckState copyWith({
    List<FeedItem>? items,
    int? index,
    List<SwipeRecord>? history,
    List<FeedItem>? saved,
    Map<String, double>? taste,
    Map<String, SwipeAction>? seen,
    Set<String>? seenTitles,
  }) => DeckState(
    items: items ?? this.items,
    index: index ?? this.index,
    history: history ?? this.history,
    saved: saved ?? this.saved,
    taste: taste ?? this.taste,
    seen: seen ?? this.seen,
    seenTitles: seenTitles ?? this.seenTitles,
  );
}

/// All deck mutations go through here and are synchronous.
///
/// Race-condition rules:
/// * A swipe names the card it is for. If that card is no longer on top
///   (it was already swiped, or an undo changed the deck), the swipe is
///   ignored. So a double fling, a gesture that ends after an undo, or a
///   late animation callback can never skip a second card by accident.
/// * State is committed the moment a swipe is decided, never when the
///   fly-out animation finishes. The animation only draws a copy of the
///   card that left, so nothing waits on timers or animation callbacks.
/// * New stories from the network are only ever added at the END of the
///   deck, and anything not shown yet may be removed, but the card on top
///   and every card already swiped stay where they are. A fetch finishing
///   mid-drag can't swap the card under your finger or break undo.
/// * Ranking by taste only reorders stories from [kLockedCards] places after
///   the top card onwards. The card under your finger, the one drawn beneath
///   it, and every swiped card never move, so undo always finds its card.
/// * Saving to disk never delays or reorders anything: each change is also
///   handed to the [AppStore], which writes them one at a time in the same
///   order. What was on screen is what ends up on disk, however fast you swipe.
class DeckNotifier extends Notifier<DeckState> {
  AppStore get _store => ref.read(storeProvider);

  @override
  DeckState build() {
    final snap = ref.read(snapshotProvider);
    return DeckState(
      items: List.unmodifiable(ref.read(seedItemsProvider)),
      index: 0,
      history: const [],
      saved: snap.saved,
      taste: snap.taste,
      seen: snap.seen,
      seenTitles: snap.seenTitles,
    );
  }

  /// Returns true if the swipe was applied.
  bool swipe(String itemId, SwipeAction action) {
    final s = state;
    final top = s.current;
    if (top == null || top.id != itemId) return false;

    final delta = <String, double>{};
    final step = kTasteStep[action]!;
    if (step != 0) {
      for (final f in top.features) {
        delta[f] = step;
      }
    }
    final wasSaved = s.isSaved(top.id);
    final addSaved = action == SwipeAction.save && !wasSaved;
    state = s.copyWith(
      index: s.index + 1,
      history: [
        ...s.history,
        SwipeRecord(top, action, delta, wasSavedBefore: wasSaved),
      ],
      saved: addSaved ? [top, ...s.saved] : s.saved,
      taste: _apply(s.taste, delta, 1),
      seen: {...s.seen, top.id: action},
      seenTitles: {...s.seenTitles, FeedItem.normalizeTitle(top.title)},
    );
    unawaited(_store.recordSwipe(top, action, delta, addSaved: addSaved));
    rerank();
    return true;
  }

  /// Puts the last swiped card back on top and reverses its effects.
  FeedItem? undo() {
    final s = state;
    if (s.history.isEmpty) return null;
    final last = s.history.last;
    final removeSaved = last.action == SwipeAction.save && !last.wasSavedBefore;
    state = s.copyWith(
      index: s.index - 1,
      history: s.history.sublist(0, s.history.length - 1),
      saved: removeSaved ? s.saved.where((i) => i.id != last.item.id).toList() : s.saved,
      taste: _apply(s.taste, last.tasteDelta, -1),
      seen: {...s.seen}..remove(last.item.id),
      seenTitles: {...s.seenTitles}..remove(FeedItem.normalizeTitle(last.item.title)),
    );
    unawaited(_store.undoSwipe(last.item, last.tasteDelta, removeSaved: removeSaved));
    rerank();
    return last.item;
  }

  /// Adds stories at the end of the deck, skipping any already in it, saved,
  /// or swiped in this or an earlier session (same id, link or headline).
  /// Returns how many were added.
  int appendFresh(Iterable<FeedItem> incoming) {
    final s = state;
    final ids = {for (final i in s.items) i.id, for (final i in s.saved) i.id, ...s.seen.keys};
    final titles = {for (final i in s.items) FeedItem.normalizeTitle(i.title), ...s.seenTitles};
    final fresh = <FeedItem>[];
    for (final item in incoming) {
      if (ids.add(item.id) && titles.add(FeedItem.normalizeTitle(item.title))) fresh.add(item);
    }
    if (fresh.isEmpty) return 0;
    state = s.copyWith(items: List.unmodifiable([...s.items, ...fresh]));
    rerank();
    return fresh.length;
  }

  /// Puts the stories you haven't seen yet in the order you're most likely to
  /// enjoy them, with a few "Surprise me" picks mixed in. Cheap, and safe to
  /// call at any time: it never moves the first [kLockedCards] unseen cards or
  /// anything already swiped.
  void rerank({DateTime? now}) {
    if (!ref.read(rankingEnabledProvider)) return;
    final s = state;
    final from = math.min(s.items.length, s.index + kLockedCards);
    if (s.items.length - from < 2) return;
    final ranked = rank(
      s.items.sublist(from),
      taste: s.taste,
      explorePercent: ref.read(settingsProvider).explorePercent,
      seed: ref.read(rankSeedProvider),
      now: now ?? DateTime.now(),
    );
    var same = true;
    for (var i = 0; i < ranked.length; i++) {
      if (ranked[i].id != s.items[from + i].id) {
        same = false;
        break;
      }
    }
    if (same) return;
    state = s.copyWith(items: List.unmodifiable([...s.items.take(from), ...ranked]));
  }

  /// Drops stories that haven't been shown yet and match [test] (for example
  /// when a source is turned off). The top card and everything behind it in
  /// history are never touched.
  void removeUpcoming(bool Function(FeedItem) test) {
    final s = state;
    final keep = s.index + 1; // the top card stays
    if (s.items.length <= keep) return;
    final upcoming = s.items.sublist(keep);
    final kept = upcoming.where((i) => !test(i)).toList();
    if (kept.length == upcoming.length) return;
    state = s.copyWith(items: List.unmodifiable([...s.items.take(keep), ...kept]));
  }

  /// Save / unsave from the article screen or the Saved list.
  void toggleSave(FeedItem item) {
    final s = state;
    final nowSaved = !s.isSaved(item.id);
    state = s.copyWith(saved: nowSaved ? [item, ...s.saved] : s.saved.where((i) => i.id != item.id).toList());
    unawaited(_store.setSaved(item, nowSaved));
  }

  /// Gives onboarding topics a small head start.
  void seedTopics(Iterable<String> topics) {
    final delta = <String, double>{for (final topic in topics) 'cat:$topic': 0.5};
    if (delta.isEmpty) return;
    state = state.copyWith(taste: _apply(state.taste, delta, 1));
    unawaited(_store.adjustTaste(delta));
  }

  void resetTaste() {
    // History deltas are cleared too, so undo can't resurrect old weights.
    state = state.copyWith(
      taste: const {},
      history: [
        for (final r in state.history) SwipeRecord(r.item, r.action, const {}, wasSavedBefore: r.wasSavedBefore),
      ],
    );
    unawaited(_store.clearTaste());
  }

  static Map<String, double> _apply(Map<String, double> base, Map<String, double> delta, int sign) {
    if (delta.isEmpty) return base;
    final out = Map<String, double>.from(base);
    delta.forEach((k, v) {
      final nv = (out[k] ?? 0) + v * sign;
      if (nv.abs() < 1e-9) {
        out.remove(k);
      } else {
        out[k] = nv;
      }
    });
    return Map.unmodifiable(out);
  }
}

final deckProvider = NotifierProvider<DeckNotifier, DeckState>(DeckNotifier.new);
