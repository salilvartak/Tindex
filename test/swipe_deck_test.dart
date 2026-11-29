import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tindex/core/sample_data.dart';
import 'package:tindex/core/theme.dart';
import 'package:tindex/domain/deck_controller.dart';
import 'package:tindex/domain/feed_item.dart';
import 'package:tindex/features/deck/swipe_deck.dart';

void main() {
  late ProviderContainer container;
  late List<FeedItem> opened;

  DeckState state() => container.read(deckProvider);
  Finder card(String id) => find.byKey(ValueKey('card-$id'));
  SwipeDeckState deckState(WidgetTester t) => t.state<SwipeDeckState>(find.byType(SwipeDeck));

  Future<void> pumpDeck(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(overrides: [seedItemsProvider.overrideWithValue(sampleItems())]);
    addTearDown(container.dispose);
    opened = [];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SwipeDeck(onOpen: opened.add),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('two fast flings move exactly two cards, in order', (tester) async {
    await pumpDeck(tester);
    await tester.fling(card('s1'), const Offset(300, 0), 2000);
    await tester.pump(const Duration(milliseconds: 40)); // first card still flying
    expect(deckState(tester).ghostCount, 1);
    await tester.fling(card('s2'), const Offset(-300, 0), 2000);
    await tester.pumpAndSettle();

    expect(state().history.map((r) => (r.item.id, r.action)), [('s1', SwipeAction.like), ('s2', SwipeAction.skip)]);
    expect(state().current!.id, 's3');
    expect(deckState(tester).ghostCount, 0);
  });

  testWidgets('undo while the card is still flying brings it back once', (tester) async {
    await pumpDeck(tester);
    await tester.fling(card('s1'), const Offset(300, 0), 2000);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byKey(const ValueKey('undo')));
    await tester.pumpAndSettle();

    expect(state().current!.id, 's1');
    expect(state().history, isEmpty);
    expect(state().taste, isEmpty);
    expect(deckState(tester).ghostCount, 0);
    // Not drawn twice (no leftover ghost on top of the restored card).
    expect(find.text('Coastal towns test floating barriers to slow beach erosion'), findsOneWidget);
  });

  testWidgets('a drag that is still going when undo happens is dropped', (tester) async {
    await pumpDeck(tester);
    await tester.fling(card('s1'), const Offset(300, 0), 2000);
    await tester.pumpAndSettle();
    expect(state().current!.id, 's2');

    // Start dragging s2, then undo with another finger before letting go.
    final drag = await tester.startGesture(tester.getCenter(card('s2')));
    await drag.moveBy(const Offset(40, 0));
    await tester.pump();
    await drag.moveBy(const Offset(40, 0));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('undo')));
    await tester.pump();
    // Keep dragging far past the like threshold and release.
    await drag.moveBy(const Offset(300, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    // s1 came back and must NOT have been liked by the old s2 drag.
    expect(state().current!.id, 's1');
    expect(state().history, isEmpty);
  });

  testWidgets('dragging up saves; small drags snap back and change nothing', (tester) async {
    await pumpDeck(tester);
    await tester.drag(card('s1'), const Offset(20, -30));
    await tester.pumpAndSettle();
    expect(state().index, 0);

    await tester.drag(card('s1'), const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(state().saved.map((i) => i.id), ['s1']);
    expect(state().taste, isEmpty);
    expect(state().current!.id, 's2');
  });

  testWidgets('tap opens the card that is on top', (tester) async {
    await pumpDeck(tester);
    await tester.tap(card('s1'));
    await tester.pump();
    expect(opened.map((i) => i.id), ['s1']);
  });

  testWidgets('leaving the screen mid-flight does not crash or leak', (tester) async {
    await pumpDeck(tester);
    await tester.fling(card('s1'), const Offset(300, 0), 2000);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('rapid undo spam never goes past the start', (tester) async {
    await pumpDeck(tester);
    await tester.fling(card('s1'), const Offset(300, 0), 2000);
    await tester.pump(const Duration(milliseconds: 30));
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const ValueKey('undo')));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pumpAndSettle();
    expect(state().index, 0);
    expect(state().current!.id, 's1');
    expect(deckState(tester).ghostCount, 0);
  });

  testWidgets('stories arriving from the network mid-drag do not disturb the swipe', (tester) async {
    await pumpDeck(tester);
    final drag = await tester.startGesture(tester.getCenter(card('s1')));
    await drag.moveBy(const Offset(60, 0));
    await tester.pump();

    // A fetch finishes while the finger is still down.
    final extra = sampleItems()
        .take(2)
        .map(
          (i) => FeedItem(
            id: 'net-${i.id}',
            kind: i.kind,
            title: 'Network ${i.title}',
            feed: i.feed,
            source: i.source,
            url: 'https://example.com/net-${i.id}',
            publishedAt: i.publishedAt,
          ),
        );
    expect(container.read(deckProvider.notifier).appendFresh(extra), 2);
    await tester.pump();
    expect(find.byKey(const ValueKey('card-s1')), findsOneWidget); // same card still under the finger

    await drag.moveBy(const Offset(250, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    expect(state().history.map((r) => r.item.id), ['s1']);
    expect(state().current!.id, 's2');
    expect(state().items, hasLength(9));
  });

  testWidgets('new stories turn the "all caught up" screen back into cards', (tester) async {
    await pumpDeck(tester);
    final notifier = container.read(deckProvider.notifier);
    for (final item in sampleItems()) {
      notifier.swipe(item.id, SwipeAction.skip);
    }
    await tester.pumpAndSettle();
    expect(find.text("You're all caught up"), findsOneWidget);

    notifier.appendFresh([
      FeedItem(
        id: 'fresh',
        kind: ItemKind.news,
        title: 'Fresh story',
        feed: 'BBC News',
        source: 'BBC News',
        url: 'https://example.com/fresh',
        publishedAt: DateTime.now(),
        category: 'World',
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text("You're all caught up"), findsNothing);
    expect(find.text('Fresh story'), findsOneWidget);
    await tester.fling(card('fresh'), const Offset(300, 0), 2000);
    await tester.pumpAndSettle();
    expect(state().history.last.item.id, 'fresh');
  });
}
