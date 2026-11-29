import 'package:flutter_test/flutter_test.dart';
import 'package:tindex/data/feed_parser.dart';
import 'package:tindex/data/sources.dart';
import 'package:tindex/data/topics.dart';
import 'package:tindex/domain/feed_item.dart';

// Small made-up feeds in the shapes the real ones use.
const _rss = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/" xmlns:content="http://purl.org/rss/1.0/modules/content/" xmlns:dc="http://purl.org/dc/elements/1.1/">
<channel><title>Example</title>
<item>
  <title><![CDATA[Council &amp; residents agree new flood defences]]></title>
  <description><![CDATA[Work on the flood wall will start in spring, the council said on Sunday. It&#8217;s the biggest project for years.]]></description>
  <link>http://www.example.com/news/flood-defences?traffic_source=rss</link>
  <pubDate>Sun, 29 Nov 2026 05:44:12 GMT</pubDate>
  <category>Environment</category>
  <media:thumbnail width="240" height="135" url="https://ichef.bbci.co.uk/ace/standard/240/cpsprodpb/abc/live/x.jpg"/>
</item>
<item>
  <title>Second story</title>
  <description>Short</description>
  <link>https://example.com/two</link>
  <pubDate>Sat, 28 Nov 2026 23:00:00 -0500</pubDate>
  <enclosure url="https://example.com/pic.png" type="image/png" length="1"/>
</item>
<item>
  <title>Story with picture in the body</title>
  <link>https://example.com/three</link>
  <pubDate>Sat, 28 Nov 2026 10:00:00 +0000</pubDate>
  <content:encoded><![CDATA[<p>The lede paragraph is long enough to be a summary.</p><img alt="x" width="640" src="//cdn.example.com/body.jpg">]]></content:encoded>
</item>
<item><title></title><link>https://example.com/empty-title</link></item>
<item><title>No link</title></item>
<item><title>Bad scheme</title><link>javascript:alert(1)</link></item>
</channel></rss>''';

const _atom = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
<title>Example Atom</title>
<entry>
  <title type="html"><![CDATA[Phone makers bring back replaceable batteries]]></title>
  <link rel="alternate" type="text/html" href="https://example.com/batteries"/>
  <link rel="replies" href="https://example.com/batteries#comments"/>
  <published>2026-11-28T19:29:18-05:00</published>
  <updated>2026-11-29T00:00:00+00:00</updated>
  <category scheme="https://example.com" term="Gadgets"/>
  <content type="html"><![CDATA[<img alt="x" src="https://cdn.example.com/hero.jpg?w=1200&amp;h=800"><p>Repair rules push designs where the battery can be swapped.</p>]]></content>
</entry>
</feed>''';

const _source = FeedSource(name: 'Test Feed', kindLabel: 'News · RSS', url: 'https://example.com/feed');
final _now = DateTime.utc(2026, 11, 29, 8);

void main() {
  group('RSS', () {
    final items = FeedParser.parse(_rss, source: _source, now: _now);

    test('keeps good items and skips ones with no title, no link or an unsafe link', () {
      expect(items.map((i) => i.title), [
        'Council & residents agree new flood defences',
        'Second story',
        'Story with picture in the body',
      ]);
    });

    test('cleans HTML and entities, upgrades http to https, drops tracking in the id', () {
      final a = items.first;
      expect(a.summary, startsWith('Work on the flood wall'));
      expect(a.summary, contains('It’s the biggest project'));
      expect(a.url, startsWith('https://www.example.com/news/flood-defences'));
      expect(a.id, FeedItem.idFor('https://example.com/news/flood-defences'));
      expect(a.feed, 'Test Feed');
    });

    test('a too-short description is not used as a summary', () {
      expect(items[1].summary, isNull);
    });

    test('reads RFC 822 dates including numeric time zones', () {
      expect(items[0].publishedAt, DateTime.utc(2026, 11, 29, 5, 44, 12));
      expect(items[1].publishedAt, DateTime.utc(2026, 11, 29, 4)); // 23:00 at -0500
    });

    test('finds images in thumbnails, enclosures and the story body', () {
      expect(items[0].imageUrl, 'https://ichef.bbci.co.uk/ace/standard/800/cpsprodpb/abc/live/x.jpg');
      expect(items[1].imageUrl, 'https://example.com/pic.png');
      expect(items[2].imageUrl, 'https://cdn.example.com/body.jpg');
      expect(items[2].summary, 'The lede paragraph is long enough to be a summary.');
    });
  });

  group('Atom', () {
    final items = FeedParser.parse(_atom, source: _source, now: _now);

    test('uses the alternate link, published date and html content', () {
      expect(items, hasLength(1));
      final a = items.single;
      expect(a.url, 'https://example.com/batteries');
      expect(a.publishedAt, DateTime.utc(2026, 11, 29, 0, 29, 18));
      expect(a.summary, 'Repair rules push designs where the battery can be swapped.');
      expect(a.imageUrl, 'https://cdn.example.com/hero.jpg?w=1200&h=800');
    });
  });

  group('bad input', () {
    test('an HTML error page is rejected, not parsed as a feed', () {
      expect(
        () => FeedParser.parse(
          '<HTML><HEAD><TITLE>Access Denied</TITLE></HEAD><BODY>nope</BODY></HTML>',
          source: _source,
        ),
        throwsFormatException,
      );
    });

    test('text that is not XML is rejected', () {
      expect(() => FeedParser.parse('Forbidden', source: _source), throwsFormatException);
    });

    test('a future date is clamped to now', () {
      final xml =
          '<rss version="2.0"><channel><item><title>Future</title><link>https://e.com/f</link>'
          '<pubDate>Fri, 01 Jan 2027 00:00:00 GMT</pubDate></item></channel></rss>';
      expect(FeedParser.parse(xml, source: _source, now: _now).single.publishedAt, _now);
    });
  });

  group('helpers', () {
    test('truncate prefers a sentence end', () {
      final text = 'First sentence is here. ' * 20;
      final out = FeedParser.truncate(text.trim(), 80);
      expect(out.length, lessThanOrEqualTo(80));
      expect(out, endsWith('.'));
    });

    test('url normalisation treats tracking links and www as the same story', () {
      expect(FeedItem.idFor('https://www.example.com/a/b/?utm_source=x#top'), FeedItem.idFor('http://example.com/a/b'));
      expect(
        FeedItem.idFor('https://news.ycombinator.com/item?id=1'),
        isNot(FeedItem.idFor('https://news.ycombinator.com/item?id=2')),
      );
    });
  });

  group('topics', () {
    String t(String title, {List<String> tags = const [], String fallback = 'World'}) =>
        topicFor(title: title, tags: tags, fallback: fallback);

    test('picks a topic from the headline', () {
      expect(t('NASA rocket launch delayed again'), 'Space');
      expect(t('Heatwave and floods hit crops, climate scientists warn'), 'Climate');
      expect(t('OpenAI releases a new model'), 'AI');
      expect(t('Premier League title race tightens'), 'Sports');
      expect(t('Startup raises Series A funding'), 'Startups');
      expect(t('Derby day arrives as Liverpool find belief again'), 'Sports');
      expect(t('The best Black Friday deals we could find', fallback: 'Tech'), 'Tech');
    });

    test('uses tags too, and falls back to the source topic', () {
      expect(t('An update', tags: ['Health']), 'Health');
      expect(t('Something with no clues', fallback: 'Tech'), 'Tech');
    });

    test('matches whole words only', () {
      expect(t('Said to be fair', fallback: 'World'), 'World'); // "ai" is not inside "said"
    });
  });
}
