import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'domain/app_state.dart';
import 'features/onboarding/login_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/home_shell.dart';

void main() => runApp(const ProviderScope(child: TindexApp()));

class TindexApp extends ConsumerWidget {
  const TindexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final stage = ref.watch(appStageProvider);

    return MaterialApp(
      title: 'Tindex',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final base = mq.textScaler.scale(1);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(base * settings.textSize.scale)),
          child: child!,
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: switch (stage) {
          AppStage.login => const LoginScreen(key: ValueKey('login')),
          AppStage.onboarding => const OnboardingScreen(key: ValueKey('onboarding')),
          AppStage.home => const HomeShell(key: ValueKey('home')),
        },
      ),
    );
  }
}
