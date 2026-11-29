import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../domain/deck_controller.dart';
import '../../domain/feed_item.dart';
import 'feed_card.dart';

/// The card stack: drag right = like, left = skip, up = save, tap = open.
///
/// How this avoids swipe races:
/// 1. The deck is committed synchronously the moment a swipe is decided
///    (`DeckNotifier.swipe(id, action)`). The card that flies away is a
///    "ghost": a picture of the card that already left, with its own
///    animation controller. No deck state changes when an animation ends.
/// 2. Every drag remembers the id of the card it started on. If that card
///    is no longer on top when the drag ends (undo, or it was already
///    swiped), the drag is dropped instead of being applied to another card.
/// 3. The top card is keyed by its id, so a new card always gets a fresh
///    gesture recognizer and can't inherit a half-finished drag.
/// 4. Undo removes any ghost of the card it brings back, so a card can't be
///    on screen twice.
/// 5. Ghost controllers are disposed after the frame that stops drawing
///    them, and all of them are disposed with the widget.
class SwipeDeck extends ConsumerStatefulWidget {
  const SwipeDeck({
    super.key,
    required this.onOpen,
    this.onAction,
    this.onUndo,
    this.onRefresh,
    this.refreshing = false,
  });

  final ValueChanged<FeedItem> onOpen;

  /// Asks for new stories from the "all caught up" screen.
  final VoidCallback? onRefresh;
  final bool refreshing;
  final ValueChanged<SwipeAction>? onAction;

  /// Called with true if a card came back, false if there was nothing to undo.
  final ValueChanged<bool>? onUndo;

  @override
  ConsumerState<SwipeDeck> createState() => SwipeDeckState();
}

class _Ghost {
  _Ghost(this.item, this.action, this.controller, this.position);
  final FeedItem item;
  final SwipeAction action;
  final AnimationController controller;
  final Animation<Offset> position;
}

@visibleForTesting
class SwipeDeckState extends ConsumerState<SwipeDeck> with TickerProviderStateMixin {
  static const _flyDuration = Duration(milliseconds: 280);
  static const _flingVelocity = 900.0;

  /// Space under the cards for the floating undo button (it overlaps the
  /// card edge but must stay inside the deck's bounds to be tappable).
  static const _overhang = 26.0;

  late final AnimationController _settle;
  Animation<Offset>? _settleAnim;

  Offset _drag = Offset.zero;
  String? _dragId;
  Size _size = const Size(360, 560);
  final List<_Ghost> _ghosts = [];

  @visibleForTesting
  int get ghostCount => _ghosts.length;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 240))
      ..addListener(() {
        final a = _settleAnim;
        if (a != null) setState(() => _drag = a.value);
      });
  }

  @override
  void dispose() {
    _settle.dispose();
    for (final g in _ghosts) {
      g.controller.dispose();
    }
    _ghosts.clear();
    super.dispose();
  }

  double get _hThreshold => _size.width * 0.28;
  double get _uThreshold => _size.height * 0.18;

  void _stopSettle() {
    _settle.stop();
    _settleAnim = null;
  }

  void _settleTo(Offset target, {Offset? from}) {
    final start = from ?? _drag;
    if (start == target) return;
    _settleAnim = Tween<Offset>(
      begin: start,
      end: target,
    ).animate(CurvedAnimation(parent: _settle, curve: Curves.easeOutBack));
    _settle
      ..reset()
      ..forward();
  }

  // ---- gestures ----

  void _onPanStart(FeedItem top) {
    _stopSettle();
    _dragId = top.id;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final id = _dragId;
    if (id == null) return;
    if (ref.read(deckProvider).current?.id != id) {
      _dragId = null;
      _settleTo(Offset.zero);
      return;
    }
    setState(() => _drag += d.delta);
  }

  void _onPanEnd(DragEndDetails d) {
    final id = _dragId;
    _dragId = null;
    final top = ref.read(deckProvider).current;
    if (id == null || top == null || top.id != id) {
      _settleTo(Offset.zero);
      return;
    }
    final action = _decide(d.velocity.pixelsPerSecond);
    if (action == null) {
      _settleTo(Offset.zero);
    } else {
      _commit(top, action);
    }
  }

  void _onPanCancel() {
    _dragId = null;
    _settleTo(Offset.zero);
  }

  SwipeAction? _decide(Offset v) {
    final dx = _drag.dx, dy = _drag.dy;
    final upward = -dy > dx.abs();
    if (upward && (dy < -_uThreshold || (v.dy < -_flingVelocity && dy < -24))) return SwipeAction.save;
    if (dx > _hThreshold || (v.dx > _flingVelocity && dx > 24)) return SwipeAction.like;
    if (dx < -_hThreshold || (v.dx < -_flingVelocity && dx < -24)) return SwipeAction.skip;
    return null;
  }

  Offset _exitFor(SwipeAction a, Offset from) => switch (a) {
    SwipeAction.like => Offset(_size.width * 1.6, from.dy + 60),
    SwipeAction.skip => Offset(-_size.width * 1.6, from.dy + 60),
    SwipeAction.save => Offset(from.dx * 0.5, -_size.height * 1.4),
  };

  /// Commits a swipe on [item] and flies a ghost of it away.
  void _commit(FeedItem item, SwipeAction action) {
    _stopSettle();
    final applied = ref.read(deckProvider.notifier).swipe(item.id, action);
    if (!applied) {
      _settleTo(Offset.zero);
      return;
    }
    HapticFeedback.selectionClick();
    final ctrl = AnimationController(vsync: this, duration: _flyDuration);
    final pos = Tween<Offset>(
      begin: _drag,
      end: _exitFor(action, _drag),
    ).animate(CurvedAnimation(parent: ctrl, curve: Curves.easeOutCubic));
    final ghost = _Ghost(item, action, ctrl, pos);
    setState(() {
      _ghosts.add(ghost);
      _drag = Offset.zero;
    });
    widget.onAction?.call(action);
    ctrl.forward().whenComplete(() => _dropGhost(ghost));
  }

  void _dropGhost(_Ghost g) {
    if (!mounted || !_ghosts.contains(g)) return;
    g.controller.stop();
    setState(() => _ghosts.remove(g));
    // Dispose after the frame that stops drawing it.
    WidgetsBinding.instance.addPostFrameCallback((_) => g.controller.dispose());
  }

  /// Brings the last card back. Safe to call at any time, mid-drag or mid-fly.
  void undo() {
    _stopSettle();
    _dragId = null;
    final history = ref.read(deckProvider).history;
    final lastAction = history.isEmpty ? null : history.last.action;
    final item = ref.read(deckProvider.notifier).undo();
    if (item == null || lastAction == null) {
      widget.onUndo?.call(false);
      return;
    }
    // Still flying away: pull it back from where it is now.
    // Already gone: bring it back in from the side it left.
    final flying = _ghosts.where((g) => g.item.id == item.id).toList();
    final Offset from;
    if (flying.isNotEmpty) {
      from = flying.last.position.value;
      for (final g in flying) {
        _dropGhost(g);
      }
    } else {
      from = _exitFor(lastAction, Offset.zero) * 0.7;
    }
    setState(() => _drag = from);
    _settleTo(Offset.zero, from: from);
    widget.onUndo?.call(true);
  }

  /// Accessible / programmatic swipe on the current top card.
  void swipeTop(SwipeAction a) {
    final top = ref.read(deckProvider).current;
    if (top != null) _commit(top, a);
  }

  // ---- build ----

  double _rotationFor(Offset o) => (o.dx / math.max(_size.width, 1)) * 0.35;

  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(deckProvider);
    final top = deck.current;
    final next = deck.next;
    final c = context.tx;

    return LayoutBuilder(
      builder: (context, box) {
        _size = Size(box.maxWidth, math.max(box.maxHeight - _overhang, 1));
        final progress = math.max(_drag.dx.abs() / _hThreshold, -_drag.dy / _uThreshold).clamp(0.0, 1.0);
        final upward = -_drag.dy > _drag.dx.abs();

        return Stack(
          children: [
            if (top == null && _ghosts.isEmpty)
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                bottom: _overhang,
                child: _CaughtUp(onRefresh: widget.onRefresh, refreshing: widget.refreshing),
              ),
            if (next != null)
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                bottom: _overhang,
                key: ValueKey('back-${next.id}'),
                child: IgnorePointer(
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - progress)),
                    child: Transform.scale(
                      scale: 0.94 + 0.06 * progress,
                      child: FeedCard(item: next, elevated: false),
                    ),
                  ),
                ),
              ),
            if (top != null)
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                bottom: _overhang,
                key: ValueKey('top-${top.id}'),
                child: Semantics(
                  label: top.title,
                  hint: 'Swipe right to like, left to skip, up to save. Double tap to read.',
                  customSemanticsActions: {
                    const CustomSemanticsAction(label: 'Like'): () => swipeTop(SwipeAction.like),
                    const CustomSemanticsAction(label: 'Skip'): () => swipeTop(SwipeAction.skip),
                    const CustomSemanticsAction(label: 'Save'): () => swipeTop(SwipeAction.save),
                  },
                  child: GestureDetector(
                    key: ValueKey('card-${top.id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onOpen(top),
                    onPanStart: (_) => _onPanStart(top),
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    onPanCancel: _onPanCancel,
                    child: Transform.translate(
                      offset: _drag,
                      child: Transform.rotate(
                        angle: _rotationFor(_drag),
                        child: FeedCard(
                          item: top,
                          likeOpacity: upward ? 0 : _drag.dx / 110,
                          skipOpacity: upward ? 0 : -_drag.dx / 110,
                          saveOpacity: upward ? -_drag.dy / 100 : 0,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            for (final g in _ghosts)
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                bottom: _overhang,
                key: ObjectKey(g),
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: g.controller,
                    builder: (context, child) => Transform.translate(
                      offset: g.position.value,
                      child: Transform.rotate(angle: _rotationFor(g.position.value), child: child),
                    ),
                    child: FeedCard(
                      item: g.item,
                      likeOpacity: g.action == SwipeAction.like ? 1 : 0,
                      skipOpacity: g.action == SwipeAction.skip ? 1 : 0,
                      saveOpacity: g.action == SwipeAction.save ? 1 : 0,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 12,
              bottom: 0,
              child: _UndoButton(enabled: deck.canUndo, onPressed: undo, color: c.ink, iconColor: c.onInk),
            ),
          ],
        );
      },
    );
  }
}

class _UndoButton extends StatelessWidget {
  const _UndoButton({required this.enabled, required this.onPressed, required this.color, required this.iconColor});
  final bool enabled;
  final VoidCallback onPressed;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Undo last swipe',
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        elevation: 6,
        shadowColor: const Color(0x66111114),
        child: InkWell(
          key: const ValueKey('undo'),
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.undo_rounded, color: enabled ? iconColor : iconColor.withValues(alpha: 0.4)),
          ),
        ),
      ),
    );
  }
}

class _CaughtUp extends StatelessWidget {
  const _CaughtUp({required this.onRefresh, required this.refreshing});
  final VoidCallback? onRefresh;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: c.card, shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, size: 34, color: c.accent),
            ),
            const SizedBox(height: 14),
            Text(
              "You're all caught up",
              style: TextStyle(fontFamily: kHeadline, fontSize: 24, fontWeight: FontWeight.w700, color: c.ink),
            ),
            const SizedBox(height: 10),
            Text(
              'New stories arrive every few minutes. Check again, or come back soon.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.5, color: c.muted),
            ),
            const SizedBox(height: 18),
            TextButton(
              onPressed: refreshing ? null : onRefresh,
              style: TextButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.onInk,
                disabledBackgroundColor: c.border,
                disabledForegroundColor: c.muted,
                minimumSize: const Size(190, 48),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontFamily: kBody, fontSize: 15, fontWeight: FontWeight.w600),
              ),
              child: Text(refreshing ? 'Checking…' : 'Check for new stories'),
            ),
          ],
        ),
      ),
    );
  }
}
