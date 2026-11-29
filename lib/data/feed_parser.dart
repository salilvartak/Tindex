import 'package:xml/xml.dart';

import '../domain/feed_item.dart';
import 'sources.dart';
import 'topics.dart';

/// Reads RSS 2.0 and Atom feeds into [FeedItem]s. Pure function of its input,
/// so it can be tested without a network.
class FeedParser {
  const FeedParser._();

  static const _maxSummary = 300;

  /// Throws [FormatException] if [body] is not an RSS or Atom feed
  /// (for example an HTML "access denied" page).
  static List<FeedItem> parse(String body, {required FeedSource source, DateTime? now}) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(body.trim());
    } on XmlException catch (e) {
      throw FormatException('Not a valid feed: ${e.message}');
    }
    final root = doc.rootElement;
    final rootName = root.name.local.toLowerCase();
    final isAtom = rootName == 'feed';
    if (!isAtom && rootName != 'rss' && rootName != 'rdf') {
      throw FormatException('Not a feed (root element <${root.name.local}>)');
    }

    final entries = root.descendantElements.where((e) => e.name.local == (isAtom ? 'entry' : 'item'));
    final clock = now ?? DateTime.now();
    final out = <FeedItem>[];
    for (final e in entries) {
      final item = _parseEntry(e, source, isAtom, clock);
      if (item != null) out.add(item);
    }
    return out;
  }

  static FeedItem? _parseEntry(XmlElement e, FeedSource source, bool isAtom, DateTime now) {
    final title = cleanText(_text(e, 'title') ?? '');
    final link = isAtom ? _atomLink(e) : _rssLink(e);
    if (title.isEmpty || link == null) return null;
    final uri = Uri.tryParse(link);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) return null;
    final url = uri.scheme == 'http' ? uri.replace(scheme: 'https').toString() : link;

    // Candidate bodies, best first. Some feeds repeat the headline as the summary.
    final bodies = <String>[
      for (final name in isAtom ? const ['summary', 'content'] : const ['description', 'content:encoded'])
        ?_raw(e, name),
    ];
    String? summary;
    for (final b in bodies) {
      final t = cleanText(b);
      if (t.length >= 20 && t.toLowerCase() != title.toLowerCase()) {
        summary = truncate(t, _maxSummary);
        break;
      }
    }

    final tags = [
      for (final c in e.childElements.where((c) => c.name.qualified == 'category'))
        cleanText(c.getAttribute('term') ?? c.innerText),
    ].where((t) => t.isNotEmpty).toList();

    final date = _date(e, isAtom) ?? now;
    return FeedItem(
      id: FeedItem.idFor(url),
      kind: ItemKind.news,
      title: title,
      feed: source.name,
      source: source.name,
      url: url,
      publishedAt: date.isAfter(now) ? now : date,
      summary: summary,
      category: topicFor(title: title, tags: tags, summary: summary, fallback: source.defaultTopic),
      imageUrl: _image(e, bodies),
    );
  }

  // ---- element helpers (match on the qualified name so media:title never counts as title) ----

  static XmlElement? _child(XmlElement e, String qualified) {
    for (final c in e.childElements) {
      if (c.name.qualified == qualified) return c;
    }
    return null;
  }

  static String? _text(XmlElement e, String qualified) {
    final t = _child(e, qualified)?.innerText.trim();
    return t == null || t.isEmpty ? null : t;
  }

  /// Text or markup of a child, as written (HTML kept for later cleaning).
  static String? _raw(XmlElement e, String qualified) {
    final c = _child(e, qualified);
    if (c == null) return null;
    final v = (c.childElements.isEmpty ? c.innerText : c.innerXml).trim();
    return v.isEmpty ? null : v;
  }

  static String? _rssLink(XmlElement e) {
    final link = _text(e, 'link');
    if (link != null) return link;
    final guid = _child(e, 'guid');
    if (guid != null && guid.getAttribute('isPermaLink') != 'false') {
      final g = guid.innerText.trim();
      if (g.startsWith('http')) return g;
    }
    return null;
  }

  static String? _atomLink(XmlElement e) {
    String? fallback;
    for (final l in e.childElements.where((c) => c.name.qualified == 'link')) {
      final href = l.getAttribute('href');
      if (href == null || href.isEmpty) continue;
      final rel = l.getAttribute('rel');
      if (rel == null || rel == 'alternate') return href;
      fallback ??= href;
    }
    return fallback;
  }

  static DateTime? _date(XmlElement e, bool isAtom) {
    final names = isAtom ? const ['published', 'updated'] : const ['pubDate', 'dc:date', 'published', 'updated'];
    for (final n in names) {
      final t = _text(e, n);
      if (t == null) continue;
      final d = parseDate(t);
      if (d != null) return d;
    }
    return null;
  }

  // ---- images ----

  static String? _image(XmlElement e, List<String> bodies) {
    String? pick(String? url) => url == null || url.trim().isEmpty ? null : normalizeImageUrl(url.trim());

    for (final c in e.childElements.where((c) => c.name.qualified == 'media:content')) {
      final url = c.getAttribute('url');
      final type = c.getAttribute('type') ?? '';
      final medium = c.getAttribute('medium') ?? '';
      if (url != null && (medium == 'image' || type.startsWith('image/') || _looksLikeImage(url))) {
        return pick(url);
      }
    }
    final thumb = _child(e, 'media:thumbnail')?.getAttribute('url');
    if (pick(thumb) case final t?) return t;
    for (final c in e.childElements.where((c) => c.name.qualified == 'enclosure')) {
      final type = c.getAttribute('type') ?? '';
      final url = c.getAttribute('url');
      if (url != null && (type.startsWith('image/') || _looksLikeImage(url))) return pick(url);
    }
    final all = [...bodies, ?_raw(e, 'content:encoded'), ?_raw(e, 'content')];
    for (final html in all) {
      final m = _imgSrc.firstMatch(html);
      if (m != null) {
        final u = m.group(1)!;
        if (!u.startsWith('data:')) return pick(u);
      }
    }
    return null;
  }

  static final _imgSrc = RegExp(r'''<img\b[^>]*?\bsrc\s*=\s*["']([^"']+)["']''', caseSensitive: false);

  static bool _looksLikeImage(String url) =>
      RegExp(r'\.(jpe?g|png|webp|gif)(\?|$)', caseSensitive: false).hasMatch(url);

  /// https only (Android blocks plain http by default); asks for a larger BBC rendition.
  static String normalizeImageUrl(String url) {
    var u = url.replaceAll('&amp;', '&');
    if (u.startsWith('//')) u = 'https:$u';
    if (u.startsWith('http://')) u = 'https://${u.substring(7)}';
    u = u.replaceFirstMapped(RegExp(r'(ichef\.bbci\.co\.uk/ace/standard/)\d+/'), (m) => '${m.group(1)}800/');
    return u;
  }

  // ---- text cleaning ----

  static final _tag = RegExp(r'<[^>]*>');
  static final _breaks = RegExp(r'<\s*(br|/p|/div|/li|/h[1-6])\s*/?>', caseSensitive: false);
  static final _spaces = RegExp(r'\s+');
  static final _numeric = RegExp(r'&#(x[0-9a-fA-F]+|\d+);');
  static const _named = {
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
    'rsquo': '’',
    'lsquo': '‘',
    'rdquo': '”',
    'ldquo': '“',
    'copy': '©',
    'eacute': 'é',
  };

  /// Removes tags, decodes HTML entities and collapses whitespace.
  static String cleanText(String html) {
    var t = html.replaceAll(_breaks, ' ').replaceAll(_tag, ' ');
    t = t.replaceAllMapped(_numeric, (m) {
      final g = m.group(1)!;
      final code = g.startsWith('x') ? int.tryParse(g.substring(1), radix: 16) : int.tryParse(g);
      return code == null || code <= 0 || code > 0x10FFFF ? '' : String.fromCharCode(code);
    });
    t = t.replaceAllMapped(RegExp(r'&([a-zA-Z]+);'), (m) => _named[m.group(1)] ?? m.group(0)!);
    t = t.replaceAll('&amp;', '&');
    return t.replaceAll(_spaces, ' ').trim();
  }

  /// Cuts at the last sentence end that fits, else at a word, and adds an ellipsis.
  static String truncate(String text, int max) {
    if (text.length <= max) return text;
    final cut = text.substring(0, max);
    final sentence = cut.lastIndexOf(RegExp(r'[.!?]\s'));
    if (sentence > max * 0.5) return cut.substring(0, sentence + 1);
    final space = cut.lastIndexOf(' ');
    return '${cut.substring(0, space > 0 ? space : max).trimRight()}…';
  }

  // ---- dates ----

  static const _months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };
  static final _rfc822 = RegExp(
    r'(?:[A-Za-z]{3},?\s*)?(\d{1,2})\s+([A-Za-z]{3})[a-z]*\s+(\d{2,4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([A-Za-z]{1,4}|[+-]\d{4})?',
  );

  /// Parses RFC 822 ("Sun, 29 Nov 2026 05:44:12 +0000") and ISO 8601 dates, in UTC.
  static DateTime? parseDate(String s) {
    final iso = DateTime.tryParse(s.trim());
    if (iso != null) return iso.toUtc();
    final m = _rfc822.firstMatch(s);
    if (m == null) return null;
    final month = _months[m.group(2)!.toLowerCase()];
    if (month == null) return null;
    var year = int.parse(m.group(3)!);
    if (year < 100) year += year < 70 ? 2000 : 1900;
    var d = DateTime.utc(
      year,
      month,
      int.parse(m.group(1)!),
      int.parse(m.group(4)!),
      int.parse(m.group(5)!),
      int.tryParse(m.group(6) ?? '0') ?? 0,
    );
    final zone = m.group(7);
    if (zone != null && RegExp(r'^[+-]\d{4}$').hasMatch(zone)) {
      final sign = zone.startsWith('-') ? -1 : 1;
      final minutes = int.parse(zone.substring(1, 3)) * 60 + int.parse(zone.substring(3, 5));
      d = d.subtract(Duration(minutes: sign * minutes));
    }
    return d;
  }
}
