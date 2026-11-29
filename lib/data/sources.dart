enum SourceType { rss, hn }

class FeedSource {
  const FeedSource({
    required this.name,
    required this.kindLabel,
    required this.url,
    this.type = SourceType.rss,
    this.defaultTopic = 'World',
  });

  /// Shown in Settings and used as the key for turning a source on or off.
  final String name;
  final String kindLabel;
  final String url;
  final SourceType type;

  /// Topic used when nothing in the story points to a better one.
  final String defaultTopic;
}

/// Adding or removing a feed is a one-line change here.
const kFeedSources = <FeedSource>[
  FeedSource(name: 'BBC News', kindLabel: 'News · RSS', url: 'https://feeds.bbci.co.uk/news/rss.xml'),
  FeedSource(name: 'The Guardian', kindLabel: 'News · RSS', url: 'https://www.theguardian.com/world/rss'),
  FeedSource(name: 'NPR', kindLabel: 'News · RSS', url: 'https://feeds.npr.org/1001/rss.xml', defaultTopic: 'World'),
  FeedSource(name: 'Al Jazeera', kindLabel: 'News · RSS', url: 'https://www.aljazeera.com/xml/rss/all.xml'),
  FeedSource(
    name: 'Ars Technica',
    kindLabel: 'Tech · RSS',
    url: 'https://feeds.arstechnica.com/arstechnica/index',
    defaultTopic: 'Tech',
  ),
  FeedSource(
    name: 'The Verge',
    kindLabel: 'Tech · RSS',
    url: 'https://www.theverge.com/rss/index.xml',
    defaultTopic: 'Tech',
  ),
  FeedSource(
    name: 'Hacker News',
    kindLabel: 'Tech · Top stories',
    url: 'https://hacker-news.firebaseio.com/v0',
    type: SourceType.hn,
    defaultTopic: 'Tech',
  ),
];
