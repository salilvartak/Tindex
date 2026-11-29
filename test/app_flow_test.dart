import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tindex/core/sample_data.dart';
import 'package:tindex/data/feed_cache.dart';
import 'package:tindex/data/feed_repository.dart';
import 'package:tindex/data/providers.dart';
import 'package:tindex/domain/deck_controller.dart';
import 'package:tindex/main.dart';

void main() {
  Future<void> run(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          seedItemsProvider.overrideWithValue(sampleItems()),
          feedCacheProvider.overrideWithValue(MemoryFeedCache()),
          // No real network in tests: every source answers "empty".
          feedRepositoryProvider.overrideWithValue(FeedRepository(MockClient((_) async => http.Response('', 500)))),
        ],
        child: const TindexApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Sign in → skip
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();

    // Onboarding: button disabled until 3 topics
    for (final t in ['Tech', 'Science', 'Climate']) {
      await tester.tap(find.text(t));
      await tester.pump();
    }
    await tester.tap(find.text('Start swiping'));
    await tester.pumpAndSettle();

    // Deck: save the first card by dragging up
    expect(find.byKey(const ValueKey('card-s1')), findsOneWidget);
    await tester.drag(find.byKey(const ValueKey('card-s1')), const Offset(0, -300));
    await tester.pumpAndSettle();

    // Open the next card's article and come back
    await tester.tap(find.byKey(const ValueKey('card-s2')));
    await tester.pumpAndSettle();
    expect(find.text('Open link'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to cards'));
    await tester.pumpAndSettle();

    // Saved tab lists the saved story
    await tester.tap(find.text('Saved').last);
    await tester.pumpAndSettle();
    expect(find.text('Coastal towns test floating barriers to slow beach erosion'), findsOneWidget);

    // Profile: topic seeds show up, dark theme toggles
    await tester.tap(find.text('You'));
    await tester.pumpAndSettle();
    expect(find.text('MORE OF'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Text size'), 200);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -200)); // clear the floating pill
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Dark theme'));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.text('Text size'));
    expect(Theme.of(ctx).brightness, Brightness.dark);

    // Sources expand without layout errors
    await tester.scrollUntilVisible(find.text('Sources'), -200);
    await tester.tap(find.text('Sources'));
    await tester.pumpAndSettle();
    expect(find.text('Hacker News'), findsWidgets);
  }

  testWidgets('full flow on a typical phone', (tester) => run(tester, const Size(412, 915)));
  testWidgets('full flow on a small phone', (tester) => run(tester, const Size(360, 740)));
}
