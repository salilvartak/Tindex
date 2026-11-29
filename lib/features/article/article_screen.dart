import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/deck_controller.dart';
import '../../domain/feed_item.dart';

bool _opening = false;

/// Opens the article screen once, even if a tap is delivered twice quickly.
Future<void> openArticle(BuildContext context, FeedItem item) async {
  if (_opening) return;
  _opening = true;
  try {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ArticleScreen(item: item)));
  } finally {
    _opening = false;
  }
}

class ArticleScreen extends ConsumerWidget {
  const ArticleScreen({super.key, required this.item});
  final FeedItem item;

  Future<void> _openSource(BuildContext context, [String? url]) async {
    final uri = Uri.tryParse(url ?? item.url);
    var ok = false;
    if (uri != null) {
      try {
        ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        // Some phones have no in-app browser; hand the link to the default browser instead.
        if (!ok) ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        ok = false;
      }
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the page')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tx;
    final saved = ref.watch(deckProvider.select((d) => d.isSaved(item.id)));

    return Scaffold(
      backgroundColor: c.card,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.divider)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back to cards',
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.ink, size: 20),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline_rounded, size: 14, color: c.muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            item.source,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: saved ? 'Remove from Saved' : 'Save for later',
                    isSelected: saved,
                    icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: saved ? c.accent : c.ink),
                    onPressed: () => ref.read(deckProvider.notifier).toggleSave(item),
                  ),
                  IconButton(
                    tooltip: 'Share',
                    icon: Icon(Icons.share_outlined, color: c.ink, size: 20),
                    onPressed: () =>
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text('Sharing comes in a later version'))),
                  ),
                ],
              ),
            ),
            Expanded(
              child: item.isHN
                  ? _HnArticle(
                      item: item,
                      onOpen: () => _openSource(context),
                      onDiscussion: () => _openSource(context, item.discussionUrl),
                    )
                  : _NewsArticle(item: item),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.divider)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: TextButton(
                  onPressed: () => _openSource(context),
                  style: TextButton.styleFrom(
                    backgroundColor: c.bg,
                    foregroundColor: c.ink,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontFamily: kBody, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(child: Text('Read on ${item.source}', overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      const Icon(Icons.north_east_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewsArticle extends StatelessWidget {
  const _NewsArticle({required this.item});
  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    Widget bar(double f) => FractionallySizedBox(
      widthFactor: f,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 12,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: c.divider, borderRadius: BorderRadius.circular(6)),
      ),
    );
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        SizedBox(height: 220, child: StoryImage(url: item.imageUrl)),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryChip(label: item.category ?? 'News'),
                  const SizedBox(width: 8),
                  Text(item.ageLabel().toUpperCase(), style: metaStyle(c.faint)),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                item.title,
                style: TextStyle(
                  fontFamily: kHeadline,
                  fontWeight: FontWeight.w700,
                  fontSize: 28,
                  height: 1.15,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 14),
              if (item.summary != null)
                Text(
                  item.summary!,
                  style: TextStyle(fontSize: 17, height: 1.6, fontWeight: FontWeight.w500, color: c.text2),
                ),
              const SizedBox(height: 20),
              // Placeholder until milestone 2 fetches the publisher's page.
              ExcludeSemantics(child: Column(children: [bar(1), bar(0.96), bar(1), bar(0.72)])),
              Text("[Full article text from the publisher's page]", style: TextStyle(fontSize: 12, color: c.faint)),
              const SizedBox(height: 10),
              ExcludeSemantics(child: Column(children: [bar(1), bar(0.88), bar(0.94)])),
            ],
          ),
        ),
      ],
    );
  }
}

class _HnArticle extends StatelessWidget {
  const _HnArticle({required this.item, required this.onOpen, required this.onDiscussion});
  final FeedItem item;
  final VoidCallback onOpen;
  final VoidCallback onDiscussion;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 32),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(color: c.accent, width: 1.5),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('HACKER NEWS', style: metaStyle(c.accent)),
            ),
            const SizedBox(width: 8),
            Text(item.ageLabel().toUpperCase(), style: metaStyle(c.faint)),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          item.title,
          style: TextStyle(
            fontFamily: kHeadline,
            fontWeight: FontWeight.w700,
            fontSize: 30,
            height: 1.12,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Links to ${item.source}. The page opens here in the app, and the discussion is one tap away.',
          style: TextStyle(fontSize: 15, height: 1.5, color: c.muted),
        ),
        const SizedBox(height: 24),
        PillButton(label: 'Open link', trailingIcon: Icons.north_east_rounded, onPressed: onOpen, height: 52),
        const SizedBox(height: 10),
        PillButton(label: 'View discussion', filled: false, onPressed: onDiscussion, height: 52),
      ],
    );
  }
}
