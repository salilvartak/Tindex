import 'dart:math' as math;

import 'feed_item.dart';

/// How strongly each kind of learned signal counts. Topics matter most,
/// the publisher a little (it is a weaker hint than the subject).
const double kTopicWeight = 1.0;
const double kSourceWeight = 0.4;

/// A story must score below this (you have shown little interest in it) to
/// count as "outside your usual topics" for the Surprise-me slots.
const double kExploreBelow = 1.0;

/// Taste weights grow with every like; squashing keeps a long streak of likes
/// from drowning out everything else (and a few skips from burying a topic forever).
double _squash(double x) => 3 * _tanh(x / 3);

double _tanh(double x) {
  final e = math.exp(2 * x.clamp(-20.0, 20.0));
  return (e - 1) / (e + 1);
}

/// How much the taste model likes this story: positive = more like this.
double affinity(FeedItem item, Map<String, double> taste) {
  var sum = 0.0;
  for (final f in item.features) {
    final w = taste[f];
    if (w == null) continue;
    sum += w * (f.startsWith('src:') ? kSourceWeight : kTopicWeight);
  }
  return _squash(sum);
}

/// Fresher stories get a boost that fades over about a day.
double recencyBonus(FeedItem item, DateTime now) {
  final hours = math.max(0, now.difference(item.publishedAt).inMinutes) / 60;
  return 1.5 * math.exp(-hours / 18);
}

double score(FeedItem item, Map<String, double> taste, DateTime now) => affinity(item, taste) + recencyBonus(item, now);

/// A fixed number between 0 and 99 for this story and seed. The same story gets
/// the same number every time, so re-ranking after every swipe doesn't make
/// "Surprise me" cards jump around.
int stableHash(String id, int seed) {
  var h = 0x811c9dc5 ^ (seed & 0xFFFFFFFF);
  for (final unit in id.codeUnits) {
    h = ((h ^ unit) * 0x01000193) & 0xFFFFFFFF;
  }
  h ^= h >> 15;
  h = (h * 0x2c1b3c6d) & 0xFFFFFFFF;
  h ^= h >> 12;
  return h % 100;
}

/// Orders [stories] best-first for [taste], mixing in about [explorePercent]% stories you wouldn't
/// normally see (the Surprise-me slots).
///
/// * The result depends only on the set of stories, the taste, the clock and the seed, never on the
///   order they came in. Ranking twice gives the same answer, so calling it after every swipe is safe.
/// * Stories picked for surprise are spread evenly through the list, not bunched at the start or end.
/// * With [explorePercent] 0 the list is purely by score.
List<FeedItem> rank(
  List<FeedItem> stories, {
  required Map<String, double> taste,
  required int explorePercent,
  required int seed,
  required DateTime now,
}) {
  if (stories.length < 2) return List.of(stories);

  final scores = <String, double>{for (final s in stories) s.id: score(s, taste, now)};
  int byScore(FeedItem a, FeedItem b) {
    final c = scores[b.id]!.compareTo(scores[a.id]!);
    return c != 0 ? c : a.id.compareTo(b.id);
  }

  final exploit = <FeedItem>[];
  final explore = <FeedItem>[];
  for (final s in stories) {
    final picked = explorePercent > 0 && stableHash(s.id, seed) < explorePercent && affinity(s, taste) < kExploreBelow;
    (picked ? explore : exploit).add(s);
  }
  exploit.sort(byScore);
  // Surprises come in a fixed pseudo-random order, not best-first.
  explore.sort((a, b) {
    final c = stableHash(a.id, seed + 1).compareTo(stableHash(b.id, seed + 1));
    return c != 0 ? c : a.id.compareTo(b.id);
  });

  final n = stories.length, e = explore.length;
  final out = <FeedItem>[];
  var ei = 0, xi = 0;
  for (var i = 0; i < n; i++) {
    // Evenly spaced slots: a surprise whenever the running quota crosses a whole number.
    final wantSurprise = ei < e && ((i + 1) * e ~/ n) > (i * e ~/ n);
    if ((wantSurprise && ei < e) || xi >= exploit.length) {
      out.add(explore[ei++]);
    } else {
      out.add(exploit[xi++]);
    }
  }
  return out;
}
