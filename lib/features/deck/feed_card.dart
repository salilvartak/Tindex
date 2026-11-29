import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/feed_item.dart';

/// One swipeable card. Stamp opacities come from the drag position.
class FeedCard extends StatelessWidget {
  const FeedCard({
    super.key,
    required this.item,
    this.likeOpacity = 0,
    this.skipOpacity = 0,
    this.saveOpacity = 0,
    this.elevated = true,
  });

  final FeedItem item;
  final double likeOpacity;
  final double skipOpacity;
  final double saveOpacity;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Container(
      decoration: BoxDecoration(
        color: item.isHN ? c.hnCard : c.card,
        borderRadius: BorderRadius.circular(28),
        boxShadow: elevated
            ? const [
                BoxShadow(color: Color(0x0F111114), blurRadius: 2, offset: Offset(0, 1)),
                BoxShadow(color: Color(0x1F111114), blurRadius: 36, offset: Offset(0, 14)),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          item.isHN ? _HnBody(item: item) : _NewsBody(item: item),
          _Stamp(
            visible: likeOpacity,
            alignment: const Alignment(-0.82, -0.9),
            angle: -0.21,
            color: c.accent,
            label: 'LIKE',
          ),
          _Stamp(
            visible: skipOpacity,
            alignment: const Alignment(0.82, -0.9),
            angle: 0.21,
            color: c.skip,
            label: 'SKIP',
          ),
          _Stamp(
            visible: saveOpacity,
            alignment: const Alignment(0, 0.86),
            angle: 0,
            color: c.ink,
            label: 'SAVE',
            icon: Icons.bookmark,
          ),
        ],
      ),
    );
  }
}

class _NewsBody extends StatelessWidget {
  const _NewsBody({required this.item});
  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 44, child: StoryImage(url: item.imageUrl)),
        Expanded(
          flex: 56,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 36),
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
                const SizedBox(height: 10),
                Text(
                  item.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kHeadline,
                    fontWeight: FontWeight.w700,
                    fontSize: 25,
                    height: 1.15,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 10),
                if (item.summary != null)
                  Flexible(
                    child: Text(
                      item.summary!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, height: 1.5, color: c.text2),
                    ),
                  ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.source,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        'Tap to read · swipe up to save',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: 13, color: c.faint),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HnBody extends StatelessWidget {
  const _HnBody({required this.item});
  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: c.hnAccent, width: 1.5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('HACKER NEWS', style: metaStyle(c.hnAccent)),
              ),
              const SizedBox(width: 8),
              Text(item.ageLabel().toUpperCase(), style: metaStyle(c.hnMuted)),
            ],
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                item.title,
                style: TextStyle(
                  fontFamily: kHeadline,
                  fontWeight: FontWeight.w700,
                  fontSize: 32,
                  height: 1.12,
                  color: c.hnText,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Icon(Icons.link, size: 16, color: c.hnMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(item.source, style: TextStyle(fontSize: 13, color: c.hnMuted)),
              ),
              Flexible(
                child: Text(
                  'Tap to open · swipe up to save',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13, color: c.hnMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.visible,
    required this.alignment,
    required this.angle,
    required this.color,
    required this.label,
    this.icon,
  });

  final double visible;
  final Alignment alignment;
  final double angle;
  final Color color;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (visible <= 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: Align(
        alignment: alignment,
        child: Opacity(
          opacity: visible.clamp(0.0, 1.0),
          child: Transform.rotate(
            angle: angle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: context.tx.stampBg,
                border: Border.all(color: color, width: 3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, color: color, size: 22), const SizedBox(width: 6)],
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: kHeadline,
                      fontWeight: FontWeight.w700,
                      fontSize: 28,
                      letterSpacing: 2,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
