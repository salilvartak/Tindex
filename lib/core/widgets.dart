import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

TextStyle metaStyle(Color color) =>
    TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.4, color: color);

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 26});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Semantics(
      label: 'tindex',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'tindex',
              style: TextStyle(color: c.ink),
            ),
            TextSpan(
              text: '.',
              style: TextStyle(color: c.accent),
            ),
          ],
        ),
        style: TextStyle(fontFamily: kHeadline, fontWeight: FontWeight.w700, fontSize: size, letterSpacing: -0.5),
      ),
    );
  }
}

class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(999)),
      child: Text(label.toUpperCase(), style: metaStyle(c.onInk)),
    );
  }
}

class ImagePlaceholder extends StatelessWidget {
  const ImagePlaceholder({super.key, this.label = false});

  /// Shows the words "Article image" under the icon (design mock-ups only).
  final bool label;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return ColoredBox(
      color: c.imagePlaceholder,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 36, color: c.faint),
          if (label) ...[
            const SizedBox(height: 8),
            Text(
              'Article image',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.faint),
            ),
          ],
        ],
      ),
    );
  }
}

/// A story's picture, with the placeholder while it loads or if it can't.
class StoryImage extends StatelessWidget {
  const StoryImage({super.key, required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null) return const ImagePlaceholder();
    return ExcludeSemantics(
      child: CachedNetworkImage(
        imageUrl: u,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: 900,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, _) => const ImagePlaceholder(),
        errorWidget: (_, _, _) => const ImagePlaceholder(),
      ),
    );
  }
}

/// Rounded pill button in the design's style.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.icon,
    this.trailingIcon,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final IconData? icon;
  final IconData? trailingIcon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final enabled = onPressed != null;
    final bg = !enabled ? c.border : (filled ? c.ink : Colors.transparent);
    final fg = !enabled ? c.muted : (filled ? c.onInk : c.ink);
    return SizedBox(
      height: height,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg,
          disabledForegroundColor: fg,
          shape: StadiumBorder(side: filled ? BorderSide.none : BorderSide(color: c.ink, width: 1.5)),
          textStyle: const TextStyle(fontFamily: kBody, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 10)],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (trailingIcon != null) ...[const SizedBox(width: 8), Icon(trailingIcon, size: 18)],
          ],
        ),
      ),
    );
  }
}

/// Small on/off switch matching the design.
class TxSwitch extends StatelessWidget {
  const TxSwitch({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Semantics(
      toggled: value,
      label: label,
      button: true,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => onChanged(!value),
        radius: 28,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 52,
          height: 32,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: value ? c.ink : c.toggleOff, borderRadius: BorderRadius.circular(999)),
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: c.card,
              shape: BoxShape.circle,
              boxShadow: const [BoxShadow(color: Color(0x40111114), blurRadius: 3, offset: Offset(0, 1))],
            ),
          ),
        ),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(color: context.tx.card, borderRadius: BorderRadius.circular(20)),
    child: child,
  );
}
