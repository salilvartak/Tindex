import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/deck_controller.dart';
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
              child: SwipeDeck(
                onOpen: (item) => openArticle(context, item),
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
