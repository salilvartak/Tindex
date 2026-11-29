import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/deck_controller.dart';
import '../../domain/feed_item.dart';
import '../article/article_screen.dart';

enum _Filter { all, news, hn }

class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final saved = ref.watch(deckProvider.select((d) => d.saved));
    final shown = saved.where(
      (i) => switch (_filter) {
        _Filter.all => true,
        _Filter.news => !i.isHN,
        _Filter.hn => i.isHN,
      },
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 110),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saved',
                  style: TextStyle(fontFamily: kHeadline, fontWeight: FontWeight.w700, fontSize: 32, color: c.ink),
                ),
                const SizedBox(height: 4),
                Text('Swipe a card up to save it for later.', style: TextStyle(fontSize: 14, color: c.muted)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in _Filter.values)
                      _FilterChip(
                        label: switch (f) {
                          _Filter.all => 'All',
                          _Filter.news => 'News',
                          _Filter.hn => 'Hacker News',
                        },
                        selected: _filter == f,
                        onTap: () => setState(() => _filter = f),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (shown.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18)),
              child: Text(
                saved.isEmpty
                    ? 'Nothing saved yet. Swipe a card up on Discover to keep it here.'
                    : 'Nothing in this filter.',
                style: TextStyle(fontSize: 15, height: 1.45, color: c.text2),
              ),
            ),
          for (final item in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Dismissible(
                key: ValueKey('saved-${item.id}'),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(color: c.danger, borderRadius: BorderRadius.circular(18)),
                  child: const Icon(Icons.bookmark_remove_outlined, color: Colors.white),
                ),
                onDismissed: (_) {
                  // Remove by id; a no-op if it was already removed elsewhere.
                  if (ref.read(deckProvider).isSaved(item.id)) {
                    ref.read(deckProvider.notifier).toggleSave(item);
                  }
                },
                child: _SavedRow(item: item),
              ),
            ),
        ],
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.item});
  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final meta = item.isHN
        ? 'Hacker News · ${item.source} · ${item.ageLabel()}'
        : '${item.category ?? 'News'} · ${item.source} · ${item.ageLabel()}';
    return Material(
      color: c.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openArticle(context, item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: item.isHN ? c.hnCard : c.imagePlaceholder,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.isHN ? 'HN' : (item.category ?? 'NEWS').substring(0, 3).toUpperCase(),
                  style: TextStyle(
                    fontFamily: kHeadline,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: item.isHN ? c.hnAccent : c.text2,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.3, color: c.ink),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.faint),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.ink : c.card,
            border: Border.all(color: selected ? c.ink : c.border, width: 1.5),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: selected ? c.onInk : c.ink),
          ),
        ),
      ),
    );
  }
}
