import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/app_state.dart';
import '../../domain/deck_controller.dart';

const kTopics = [
  'World',
  'Politics',
  'Business',
  'Tech',
  'Science',
  'Health',
  'Climate',
  'Sports',
  'Culture',
  'Startups',
  'Programming',
  'AI',
  'Space',
  'Design',
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final Set<String> _picked = {};
  bool _done = false;

  void _finish() {
    if (_done) return; // guard against a double tap seeding twice
    _done = true;
    ref.read(deckProvider.notifier).seedTopics(_picked);
    ref.read(appStageProvider.notifier).finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    final n = _picked.length;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(alignment: Alignment.centerLeft, child: Wordmark(size: 22)),
              const SizedBox(height: 40),
              Text(
                'What do you want in your feed?',
                style: TextStyle(
                  fontFamily: kHeadline,
                  fontWeight: FontWeight.w700,
                  fontSize: 34,
                  height: 1.08,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Pick at least 3 to get started. Tindex learns the rest from your swipes.',
                style: TextStyle(fontSize: 16, height: 1.5, color: c.muted),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final t in kTopics)
                        _TopicChip(
                          label: t,
                          selected: _picked.contains(t),
                          onTap: () => setState(() => _picked.contains(t) ? _picked.remove(t) : _picked.add(t)),
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                n >= 3 ? '$n topics selected' : 'Pick ${3 - n} more',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
              const SizedBox(height: 12),
              PillButton(
                label: 'Start swiping',
                trailingIcon: Icons.arrow_forward_rounded,
                height: 56,
                onPressed: n >= 3 ? _finish : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label, required this.selected, required this.onTap});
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
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? c.ink : c.card,
            border: Border.all(color: selected ? c.ink : c.border, width: 1.5),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[Icon(Icons.check_rounded, size: 16, color: c.onInk), const SizedBox(width: 6)],
              Text(
                label,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: selected ? c.onInk : c.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
