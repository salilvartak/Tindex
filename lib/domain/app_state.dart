import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppStage { login, onboarding, home }

class AppStageNotifier extends Notifier<AppStage> {
  @override
  AppStage build() => AppStage.login;
  void go(AppStage s) => state = s;
}

final appStageProvider = NotifierProvider<AppStageNotifier, AppStage>(AppStageNotifier.new);

enum TextSize { s, m, l }

extension TextSizeX on TextSize {
  double get scale => switch (this) {
    TextSize.s => 0.9,
    TextSize.m => 1.0,
    TextSize.l => 1.15,
  };
  String get label => switch (this) {
    TextSize.s => 'S',
    TextSize.m => 'M',
    TextSize.l => 'L',
  };
}

const kSources = <(String, String)>[
  ('BBC News', 'News · RSS'),
  ('The Guardian', 'News · RSS'),
  ('NPR', 'News · RSS'),
  ('Al Jazeera', 'News · RSS'),
  ('Ars Technica', 'Tech · RSS'),
  ('The Verge', 'Tech · RSS'),
  ('Hacker News', 'Tech · Top stories'),
];

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.explorePercent = 15,
    this.disabledSources = const {},
    this.dailyDigest = true,
    this.textSize = TextSize.m,
  });

  final ThemeMode themeMode;
  final int explorePercent;
  final Set<String> disabledSources;
  final bool dailyDigest;
  final TextSize textSize;

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? explorePercent,
    Set<String>? disabledSources,
    bool? dailyDigest,
    TextSize? textSize,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    explorePercent: explorePercent ?? this.explorePercent,
    disabledSources: disabledSources ?? this.disabledSources,
    dailyDigest: dailyDigest ?? this.dailyDigest,
    textSize: textSize ?? this.textSize,
  );
}

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setDark(bool dark) => state = state.copyWith(themeMode: dark ? ThemeMode.dark : ThemeMode.light);
  void setExplore(int p) => state = state.copyWith(explorePercent: p);
  void setDigest(bool v) => state = state.copyWith(dailyDigest: v);
  void setTextSize(TextSize t) => state = state.copyWith(textSize: t);
  void toggleSource(String name) {
    final s = {...state.disabledSources};
    if (!s.remove(name)) s.add(name);
    state = state.copyWith(disabledSources: s);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
