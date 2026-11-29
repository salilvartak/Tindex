import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tindex/core/sample_data.dart';
import 'package:tindex/data/db/app_database.dart';
import 'package:tindex/data/feed_cache.dart';
import 'package:tindex/data/feed_repository.dart';
import 'package:tindex/data/providers.dart';
import 'package:tindex/data/sources.dart';
import 'package:tindex/data/store.dart';
import 'package:tindex/domain/feed_item.dart';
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

  testWidgets('closing and reopening the app keeps everything: no login again, saved stories, no repeats', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = DriftStore(AppDatabase(NativeDatabase.memory()));

    Future<void> launch({required bool firstRun}) async {
      final snapshot = (await tester.runAsync(store.load))!;
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            storeProvider.overrideWithValue(store),
            snapshotProvider.overrideWithValue(snapshot),
            if (firstRun) seedItemsProvider.overrideWithValue(sampleItems()),
            feedCacheProvider.overrideWithValue(MemoryFeedCache()),
            feedRepositoryProvider.overrideWithValue(_FixedRepo(sampleItems())),
          ],
          child: const TindexApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    // ---- first run ----
    await launch(firstRun: true);
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    for (final t in ['Tech', 'Science', 'Climate']) {
      await tester.tap(find.text(t));
      await tester.pump();
    }
    await tester.tap(find.text('Start swiping'));
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const ValueKey('card-s1')), const Offset(0, -300)); // save
    await tester.pumpAndSettle();
    await tester.fling(find.byKey(const ValueKey('card-s2')), const Offset(300, 0), 2000); // like
    await tester.pumpAndSettle();
    await tester.runAsync(store.flush);

    // ---- close the app, open it again ----
    await tester.pumpWidget(const SizedBox());
    await launch(firstRun: false);

    expect(find.text('Skip for now'), findsNothing); // no sign-in
    expect(find.text('Start swiping'), findsNothing); // no topic picker
    expect(find.byKey(const ValueKey('card-s1')), findsNothing); // swiped last time
    expect(find.byKey(const ValueKey('card-s2')), findsNothing);
    expect(find.byKey(const ValueKey('card-s3')), findsOneWidget); // next unseen story

    await tester.tap(find.text('Saved').last);
    await tester.pumpAndSettle();
    expect(find.text('Coastal towns test floating barriers to slow beach erosion'), findsOneWidget);
    await tester.runAsync(store.close);
  });
}

/// Pretends the feeds returned exactly [items], like a fresh refresh would.
class _FixedRepo extends FeedRepository {
  _FixedRepo(this.items) : super(MockClient((_) async => http.Response('', 500)));
  final List<FeedItem> items;

  @override
  Future<FetchResult> fetchAll(List<FeedSource> sources, {DateTime? now}) async => FetchResult(items, const {});
}
