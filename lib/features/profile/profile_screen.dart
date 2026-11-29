import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/sources.dart';
import '../../core/widgets.dart';
import '../../domain/app_state.dart';
import '../../domain/deck_controller.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _showSources = false;

  String _label(String feature) {
    if (feature == 'kind:hn') return 'Hacker News';
    final i = feature.indexOf(':');
    return i < 0 ? feature : feature.substring(i + 1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final deck = ref.watch(deckProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Topics only (categories + HN); sources are a separate signal.
    final topics = deck.taste.entries.where((e) => !e.key.startsWith('src:')).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final more = topics.where((e) => e.value > 0).take(4).toList();
    final less = topics.reversed.where((e) => e.value < 0).take(4).toList();
    final maxW = more.isEmpty ? 1.0 : more.first.value;

    final onCount = kFeedSources.length - settings.disabledSources.length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
        children: [
          // Profile card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(24)),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                      child: const Icon(Icons.person_outline_rounded, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Guest',
                            style: TextStyle(
                              fontFamily: kHeadline,
                              fontWeight: FontWeight.w700,
                              fontSize: 22,
                              color: c.onInk,
                            ),
                          ),
                          Text(
                            'Not signed in · saved on this phone',
                            style: TextStyle(fontSize: 13, color: c.onInk.withValues(alpha: 0.7)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _Stat(label: 'Swiped', value: '${deck.history.length}'),
                    const SizedBox(width: 8),
                    _Stat(label: 'Liked', value: '${deck.count(SwipeAction.like)}'),
                    const SizedBox(width: 8),
                    _Stat(label: 'Saved', value: '${deck.saved.length}', highlight: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Taste
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your taste',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'Learned from your likes and skips. It keeps adjusting as you swipe.',
                  style: TextStyle(fontSize: 13, height: 1.45, color: c.muted),
                ),
                const SizedBox(height: 14),
                if (more.isEmpty && less.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      'Nothing learned yet. Start swiping and your taste shows up here.',
                      style: TextStyle(fontSize: 14, color: c.text2),
                    ),
                  ),
                if (more.isNotEmpty) ...[
                  Text('MORE OF', style: metaStyle(c.muted)),
                  const SizedBox(height: 10),
                  for (final (i, e) in more.indexed) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _label(e.key),
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.ink),
                          ),
                        ),
                        Text(
                          e.value / maxW > 0.7 ? 'Strong' : (e.value / maxW > 0.4 ? 'Medium' : 'Light'),
                          style: TextStyle(fontSize: 14, color: c.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (e.value / maxW).clamp(0.05, 1.0),
                        minHeight: 8,
                        backgroundColor: c.divider,
                        color: i == 0 ? c.accent : c.text2,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (less.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('LESS OF', style: metaStyle(c.muted)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in less)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: c.lessChipBg, borderRadius: BorderRadius.circular(999)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.close_rounded, size: 14, color: c.lessChipText),
                              const SizedBox(width: 6),
                              Text(
                                _label(e.key),
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.lessChipText),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Feed
          SectionCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Feed',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Surprise me',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.ink),
                      ),
                    ),
                    Text(
                      settings.explorePercent == 0 ? 'Off' : '${settings.explorePercent}% of cards',
                      style: TextStyle(fontSize: 14, color: c.muted),
                    ),
                  ],
                ),
                Text(
                  'How often to show stories outside your usual topics.',
                  style: TextStyle(fontSize: 12, color: c.muted),
                ),
                Slider(
                  value: settings.explorePercent.toDouble(),
                  min: 0,
                  max: 40,
                  divisions: 8,
                  label: '${settings.explorePercent}%',
                  onChanged: (v) => ref.read(settingsProvider.notifier).setExplore(v.round()),
                ),
                Divider(color: c.divider, height: 1),
                InkWell(
                  onTap: () => setState(() => _showSources = !_showSources),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 58),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sources',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.ink),
                              ),
                              Text(
                                '$onCount of ${kFeedSources.length} on',
                                style: TextStyle(fontSize: 12, color: c.muted),
                              ),
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          turns: _showSources ? 0.5 : 0,
                          duration: const Duration(milliseconds: 160),
                          child: Icon(Icons.expand_more_rounded, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showSources)
                  for (final FeedSource(:name, kindLabel: kind) in kFeedSources)
                    Container(
                      constraints: const BoxConstraints(minHeight: 50),
                      padding: const EdgeInsets.only(left: 12),
                      decoration: BoxDecoration(
                        border: Border(left: BorderSide(color: c.divider, width: 2)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: c.ink),
                                ),
                                Text(kind, style: TextStyle(fontSize: 12, color: c.muted)),
                              ],
                            ),
                          ),
                          TxSwitch(
                            label: name,
                            value: !settings.disabledSources.contains(name),
                            onChanged: (_) => ref.read(settingsProvider.notifier).toggleSource(name),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // App
          SectionCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'App',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink),
                ),
                _ToggleRow(
                  label: 'Daily digest',
                  hint: 'A morning notification with your top 5 stories',
                  value: settings.dailyDigest,
                  onChanged: ref.read(settingsProvider.notifier).setDigest,
                ),
                Divider(color: c.divider, height: 1),
                _ToggleRow(
                  label: 'Dark theme',
                  hint: 'Easier on the eyes at night',
                  value: isDark,
                  onChanged: ref.read(settingsProvider.notifier).setDark,
                ),
                Divider(color: c.divider, height: 1),
                Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Text size',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.ink),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          children: [
                            for (final t in TextSize.values)
                              Semantics(
                                selected: settings.textSize == t,
                                button: true,
                                label: 'Text size ${t.label}',
                                excludeSemantics: true,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => ref.read(settingsProvider.notifier).setTextSize(t),
                                  child: Container(
                                    width: 44,
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: settings.textSize == t ? c.ink : Colors.transparent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      t.label,
                                      textScaler: TextScaler.noScaling,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11 + 3.0 * t.index,
                                        color: settings.textSize == t ? c.onInk : c.text2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Account
          SectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                _ActionRow(
                  label: 'Reset my taste',
                  hint: 'Clears likes and skips. Saved stories are kept.',
                  icon: Icons.restart_alt_rounded,
                  color: c.danger,
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset your taste?'),
                        content: const Text('Tindex forgets what you liked and skipped. Saved stories stay.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                        ],
                      ),
                    );
                    if (ok == true) ref.read(deckProvider.notifier).resetTaste();
                  },
                ),
                Divider(color: c.divider, height: 1),
                _ActionRow(
                  label: 'Sign in',
                  hint: 'Keep saved stories on every device',
                  icon: Icons.login_rounded,
                  color: c.ink,
                  onTap: () => ref.read(appStageProvider.notifier).go(AppStage.login),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text('Tindex 1.0', style: TextStyle(fontSize: 12, color: c.muted)),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.highlight = false});
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.onInk.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: kHeadline,
                fontWeight: FontWeight.w700,
                fontSize: 22,
                color: highlight ? c.accent : c.onInk,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 12, color: c.onInk.withValues(alpha: 0.7))),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.label, required this.hint, required this.value, required this.onChanged});
  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.ink),
                ),
                Text(hint, style: TextStyle(fontSize: 12, color: c.muted)),
              ],
            ),
          ),
          TxSwitch(label: label, value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.hint,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final String hint;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: color),
                  ),
                  Text(hint, style: TextStyle(fontSize: 12, color: c.muted)),
                ],
              ),
            ),
            Icon(icon, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
