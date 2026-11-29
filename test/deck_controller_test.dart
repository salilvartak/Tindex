import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tindex/core/sample_data.dart';
import 'package:tindex/domain/deck_controller.dart';

void main() {
  late ProviderContainer container;
  DeckNotifier deck() => container.read(deckProvider.notifier);
  DeckState state() => container.read(deckProvider);

  setUp(() => container = ProviderContainer(overrides: [seedItemsProvider.overrideWithValue(sampleItems())]));
  tearDown(() => container.dispose());

  test('a card can only be swiped once (duplicate swipe is ignored)', () {
    expect(deck().swipe('s1', SwipeAction.like), isTrue);
    expect(deck().swipe('s1', SwipeAction.like), isFalse);
    expect(deck().swipe('s1', SwipeAction.skip), isFalse);
    expect(state().index, 1);
    expect(state().current!.id, 's2');
    expect(state().history, hasLength(1));
  });

  test('a swipe for a card that is not on top is ignored', () {
    expect(deck().swipe('s3', SwipeAction.like), isFalse);
    expect(state().index, 0);
    expect(state().taste, isEmpty);
  });

  test('like and skip train the taste model; neither saves', () {
    deck().swipe('s1', SwipeAction.like); // World, Sample source
    deck().swipe('s2', SwipeAction.skip); // HN, github.com
    expect(state().saved, isEmpty);
    expect(state().taste['cat:World'], 1.0);
    expect(state().taste['kind:hn'], -0.5);
  });

  test('swipe up saves without touching the taste model', () {
    deck().swipe('s1', SwipeAction.save);
    expect(state().saved.map((i) => i.id), ['s1']);
    expect(state().taste, isEmpty);
  });

  test('undo reverses taste, save and position exactly', () {
    deck().swipe('s1', SwipeAction.like);
    deck().swipe('s2', SwipeAction.save);
    deck().undo();
    expect(state().current!.id, 's2');
    expect(state().saved, isEmpty);
    deck().undo();
    expect(state().current!.id, 's1');
    expect(state().taste, isEmpty);
    expect(deck().undo(), isNull);
    expect(state().index, 0);
  });

  test('undo of a save keeps a story that was already saved from the article', () {
    final first = state().current!;
    deck().toggleSave(first); // saved from article screen
    deck().swipe(first.id, SwipeAction.save);
    deck().undo();
    expect(state().isSaved(first.id), isTrue);
  });

  test('reset taste also stops undo from bringing old weights back', () {
    deck().swipe('s1', SwipeAction.like);
    deck().resetTaste();
    deck().undo();
    expect(state().taste, isEmpty);
  });
}
