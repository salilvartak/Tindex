import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/deck_controller.dart';
import '../../domain/feed_controller.dart';
import '../article/article_screen.dart';
import 'swipe_deck.dart';

class DeckScreen extends ConsumerStatefulWidget {
  const DeckScreen({super.key});

  @override
  ConsumerState<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends ConsumerState<DeckScreen> {
  String _toast = 'Right to like · left to skip · up to save · tap to read';

  void _say(String s) => setState(() => _toast = s);

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final remaining = ref.watch(deckProvider.select((d) => d.remaining));
    final hasCards = ref.watch(deckProvider.select((d) => d.items.isNotEmpty));
    // Watching this also starts the first fetch.
    final feed = ref.watch(feedProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  const Wordmark(),
                  const SizedBox(width: 12),
                  const Spacer(),
                  Flexible(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: c.chip, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        remaining > 0 ? '$remaining left today' : 'All done',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.muted),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: !hasCards
                  ? _NoStories(feed: feed, onRetry: () => ref.read(feedProvider.notifier).refresh(force: true))
                  : SwipeDeck(
                      onOpen: (item) => openArticle(context, item),
                      refreshing: feed.loading,
                      onRefresh: () => ref.read(feedProvider.notifier).refresh(),
                      onAction: (a) => _say(switch (a) {
                        SwipeAction.like => 'Liked — you’ll see more like this',
                        SwipeAction.skip => 'Skipped — you’ll see less like this',
                        SwipeAction.save => 'Saved — find it in your Saved tab',
                      }),
                      onUndo: (ok) => _say(ok ? 'Brought it back' : 'Nothing to undo yet'),
                    ),
            ),
          ),
          SizedBox(
            height: 22,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _toast,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.text2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 100), // room for the floating pill
        ],
      ),
    );
  }
}

/// Shown while the first stories load, or when none could be loaded.
class _NoStories extends StatelessWidget {
  const _NoStories({required this.feed, required this.onRetry});
  final FeedState feed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final failed = feed.loadedOnce && !feed.loading;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!failed)
              SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 3, color: c.accent))
            else
              Icon(Icons.cloud_off_rounded, size: 44, color: c.faint),
            const SizedBox(height: 18),
            Text(
              failed ? "Couldn't load stories" : 'Fetching today’s stories…',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: kHeadline, fontSize: 22, fontWeight: FontWeight.w700, color: c.ink),
            ),
            if (failed) ...[
              const SizedBox(height: 10),
              Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.5, color: c.muted),
              ),
              const SizedBox(height: 18),
              PillButton(label: 'Try again', onPressed: onRetry, height: 48),
            ],
          ],
        ),
      ),
    );
  }
}
