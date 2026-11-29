import '../domain/feed_item.dart';

/// Placeholder cards for milestone 1. Real RSS + Hacker News items replace
/// these in milestone 2. Headlines are made up.
List<FeedItem> sampleItems([DateTime? now]) {
  final t = now ?? DateTime.now();
  return [
    FeedItem(
      id: 's1',
      kind: ItemKind.news,
      feed: 'Sample feed',
      category: 'World',
      source: 'Sample source',
      url: 'https://example.com/erosion',
      publishedAt: t.subtract(const Duration(hours: 2)),
      title: 'Coastal towns test floating barriers to slow beach erosion',
      summary:
          'A handful of seaside communities are trialling modular barriers that sit offshore and break up '
          'waves before they reach the sand. Early results are mixed, and costs vary widely.',
    ),
    FeedItem(
      id: 's2',
      kind: ItemKind.hn,
      feed: 'Hacker News',
      source: 'github.com',
      url: 'https://example.com/notes',
      publishedAt: t.subtract(const Duration(minutes: 45)),
      title: 'Show HN: A tiny offline-first notes app in a single file',
    ),
    FeedItem(
      id: 's3',
      kind: ItemKind.news,
      feed: 'Sample feed',
      category: 'Science',
      source: 'Sample source',
      url: 'https://example.com/bees',
      publishedAt: t.subtract(const Duration(hours: 4)),
      title: 'How honeybees pick which flowers are worth the trip',
      summary:
          'Researchers tracked foragers across a season to see how scouts share information about distance '
          'and quality, and why some colonies ignore nearby fields.',
    ),
    FeedItem(
      id: 's4',
      kind: ItemKind.news,
      feed: 'Sample feed',
      category: 'Tech',
      source: 'Sample source',
      url: 'https://example.com/batteries',
      publishedAt: t.subtract(const Duration(hours: 6)),
      title: 'Why phone makers are bringing back replaceable batteries',
      summary:
          'New repair rules are nudging manufacturers toward designs where the battery can be swapped without '
          'special tools. Here is what changes for buyers.',
    ),
    FeedItem(
      id: 's5',
      kind: ItemKind.hn,
      feed: 'Hacker News',
      source: 'example.dev',
      url: 'https://example.com/ask',
      publishedAt: t.subtract(const Duration(hours: 1)),
      title: 'Ask HN: What is the smallest project that taught you the most?',
    ),
    FeedItem(
      id: 's6',
      kind: ItemKind.news,
      feed: 'Sample feed',
      category: 'Business',
      source: 'Sample source',
      url: 'https://example.com/cafes',
      publishedAt: t.subtract(const Duration(hours: 8)),
      title: 'Small cafés turn to shared kitchens to cut rising costs',
      summary:
          'Independent food businesses are splitting rent and equipment in commissary kitchens. Owners say it '
          'frees cash, but scheduling is a constant puzzle.',
    ),
    FeedItem(
      id: 's7',
      kind: ItemKind.news,
      feed: 'Sample feed',
      category: 'Climate',
      source: 'Sample source',
      url: 'https://example.com/pavements',
      publishedAt: t.subtract(const Duration(hours: 10)),
      title: 'Cities experiment with cooler pavements during heatwaves',
      summary:
          'Light-coloured coatings can lower street temperatures on hot afternoons. Planners are weighing glare, '
          'durability and cost before rolling them out widely.',
    ),
  ];
}
