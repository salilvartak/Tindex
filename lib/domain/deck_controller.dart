import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sample_data.dart';
import 'feed_item.dart';

enum SwipeAction { like, skip, save }

/// How much each action moves the taste weights.
/// Likes and skips train the recommendations; saving only bookmarks.
const Map<SwipeAction, double> kTasteStep = {SwipeAction.like: 1.0, SwipeAction.skip: -0.5, SwipeAction.save: 0.0};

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
  });

  factory DeckState.initial(List<FeedItem> items) =>
      DeckState(items: List.unmodifiable(items), index: 0, history: const [], saved: const [], taste: const {});

  final List<FeedItem> items;
  final int index;
  final List<SwipeRecord> history;

  /// Newest first.
  final List<FeedItem> saved;
  final Map<String, double> taste;

  FeedItem? get current => index < items.length ? items[index] : null;
  FeedItem? get next => index + 1 < items.length ? items[index + 1] : null;
  int get remaining => items.length - index;
  bool get canUndo => history.isNotEmpty;
  bool isSaved(String id) => saved.any((s) => s.id == id);
  int count(SwipeAction a) => history.where((r) => r.action == a).length;

  DeckState copyWith({int? index, List<SwipeRecord>? history, List<FeedItem>? saved, Map<String, double>? taste}) =>
      DeckState(
        items: items,
        index: index ?? this.index,
        history: history ?? this.history,
        saved: saved ?? this.saved,
        taste: taste ?? this.taste,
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
class DeckNotifier extends Notifier<DeckState> {
  @override
  DeckState build() => DeckState.initial(sampleItems());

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
    state = s.copyWith(
      index: s.index + 1,
      history: [
        ...s.history,
        SwipeRecord(top, action, delta, wasSavedBefore: wasSaved),
      ],
      saved: action == SwipeAction.save && !wasSaved ? [top, ...s.saved] : s.saved,
      taste: _apply(s.taste, delta, 1),
    );
    return true;
  }

  /// Puts the last swiped card back on top and reverses its effects.
  FeedItem? undo() {
    final s = state;
    if (s.history.isEmpty) return null;
    final last = s.history.last;
    state = s.copyWith(
      index: s.index - 1,
      history: s.history.sublist(0, s.history.length - 1),
      saved: last.action == SwipeAction.save && !last.wasSavedBefore
          ? s.saved.where((i) => i.id != last.item.id).toList()
          : s.saved,
      taste: _apply(s.taste, last.tasteDelta, -1),
    );
    return last.item;
  }

  /// Save / unsave from the article screen or the Saved list.
  void toggleSave(FeedItem item) {
    final s = state;
    state = s.copyWith(saved: s.isSaved(item.id) ? s.saved.where((i) => i.id != item.id).toList() : [item, ...s.saved]);
  }

  /// Gives onboarding topics a small head start.
  void seedTopics(Iterable<String> topics) {
    final t = Map<String, double>.from(state.taste);
    for (final topic in topics) {
      t['cat:$topic'] = (t['cat:$topic'] ?? 0) + 0.5;
    }
    state = state.copyWith(taste: t);
  }

  void resetTaste() {
    // History deltas are cleared too, so undo can't resurrect old weights.
    state = state.copyWith(
      taste: const {},
      history: [
        for (final r in state.history) SwipeRecord(r.item, r.action, const {}, wasSavedBefore: r.wasSavedBefore),
      ],
    );
  }

  void restart() {
    state = DeckState(items: state.items, index: 0, history: const [], saved: state.saved, taste: state.taste);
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
