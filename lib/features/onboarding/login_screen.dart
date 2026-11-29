import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/app_state.dart';

/// v1 keeps everything on the phone, so the sign-in buttons explain that and
/// carry on without an account. Hook real auth in here later.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  void _continue(BuildContext context, WidgetRef ref, {bool notice = true}) {
    if (notice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Accounts aren’t set up yet. Continuing without one — everything stays on this phone.'),
        ),
      );
    }
    ref.read(appStageProvider.notifier).go(AppStage.onboarding);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.tx;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(alignment: Alignment.centerLeft, child: Wordmark(size: 22)),
              const Expanded(child: _HeroCards()),
              Text(
                'The news, one swipe at a time.',
                style: TextStyle(
                  fontFamily: kHeadline,
                  fontWeight: FontWeight.w700,
                  fontSize: 34,
                  height: 1.08,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Sign in to keep your saved stories and your taste on every device.',
                style: TextStyle(fontSize: 16, height: 1.5, color: c.muted),
              ),
              const SizedBox(height: 28),
              PillButton(
                label: 'Continue with Google',
                icon: Icons.person_outline_rounded,
                onPressed: () => _continue(context, ref),
              ),
              const SizedBox(height: 10),
              PillButton(
                label: 'Continue with email',
                icon: Icons.mail_outline_rounded,
                filled: false,
                onPressed: () => _continue(context, ref),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => _continue(context, ref, notice: false),
                style: TextButton.styleFrom(foregroundColor: c.text2, minimumSize: const Size.fromHeight(44)),
                child: const Text('Skip for now', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 6),
              Text(
                'By continuing you agree to the Terms and Privacy Policy.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroCards extends StatelessWidget {
  const _HeroCards();

  @override
  Widget build(BuildContext context) {
    final c = context.tx;
    Widget bar(double w, Color col, [double h = 12]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(6)),
    );
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 280,
          height: 270,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: const Offset(-34, 10),
                child: Transform.rotate(
                  angle: -0.16,
                  child: Container(
                    width: 190,
                    height: 236,
                    padding: const EdgeInsets.all(20),
                    alignment: Alignment.bottomLeft,
                    decoration: BoxDecoration(color: c.hnCard, borderRadius: BorderRadius.circular(22)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [bar(130, c.hnMuted, 10), const SizedBox(height: 8), bar(100, c.hnMuted, 10)],
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(40, -4),
                child: Transform.rotate(
                  angle: 0.14,
                  child: Container(
                    width: 190,
                    height: 236,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [BoxShadow(color: Color(0x24111114), blurRadius: 30, offset: Offset(0, 10))],
                    ),
                    child: Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(height: 100, color: c.imagePlaceholder),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  bar(150, c.ink),
                                  const SizedBox(height: 8),
                                  bar(110, c.ink),
                                  const SizedBox(height: 14),
                                  bar(140, c.border, 8),
                                  const SizedBox(height: 6),
                                  bar(90, c.border, 8),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Positioned(
                          top: 16,
                          left: 12,
                          child: Transform.rotate(
                            angle: -0.21,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: c.stampBg,
                                border: Border.all(color: c.accent, width: 3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'LIKE',
                                style: TextStyle(
                                  fontFamily: kHeadline,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 20,
                                  letterSpacing: 2,
                                  color: c.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
