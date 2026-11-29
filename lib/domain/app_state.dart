import 'package:material_ui/material_ui.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/store.dart';

enum AppStage { login, onboarding, home }

/// Saved setting names (see `AppStore.setPref`).
const kPrefOnboarded = 'onboarded';
const kPrefTheme = 'theme';
const kPrefExplore = 'explore';
const kPrefDisabled = 'disabledSources';
const kPrefDigest = 'dailyDigest';
const kPrefTextSize = 'textSize';

class AppStageNotifier extends Notifier<AppStage> {
  bool _onboarded = false;

  /// Someone who already finished setup goes straight to their stories.
  @override
  AppStage build() {
    _onboarded = ref.read(snapshotProvider).prefs[kPrefOnboarded] == '1';
    return _onboarded ? AppStage.home : AppStage.login;
  }

  void go(AppStage s) => state = s;

  /// After sign-in (or "skip"): topics are only asked once.
  void afterLogin() => state = _onboarded ? AppStage.home : AppStage.onboarding;

  void finishOnboarding() {
    _onboarded = true;
    unawaited(ref.read(storeProvider).setPref(kPrefOnboarded, '1'));
    state = AppStage.home;
  }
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

  /// Names of feeds the user switched off (see `kFeedSources`).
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
  AppStore get _store => ref.read(storeProvider);

  /// Starts from what was saved; anything missing or unreadable falls back to the default.
  @override
  AppSettings build() {
    final p = ref.read(snapshotProvider).prefs;
    const d = AppSettings();
    Set<String> disabled = d.disabledSources;
    try {
      final raw = p[kPrefDisabled];
      if (raw != null) disabled = (jsonDecode(raw) as List).whereType<String>().toSet();
    } catch (_) {}
    return AppSettings(
      themeMode: switch (p[kPrefTheme]) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      },
      explorePercent: (int.tryParse(p[kPrefExplore] ?? '') ?? d.explorePercent).clamp(0, 40),
      disabledSources: disabled,
      dailyDigest: p[kPrefDigest] == null ? d.dailyDigest : p[kPrefDigest] == '1',
      textSize: TextSize.values.where((t) => t.name == p[kPrefTextSize]).firstOrNull ?? d.textSize,
    );
  }

  void _save(String key, String? value) => unawaited(_store.setPref(key, value));

  void setDark(bool dark) {
    state = state.copyWith(themeMode: dark ? ThemeMode.dark : ThemeMode.light);
    _save(kPrefTheme, dark ? 'dark' : 'light');
  }

  void setExplore(int p) {
    state = state.copyWith(explorePercent: p);
    _save(kPrefExplore, '$p');
  }

  void setDigest(bool v) {
    state = state.copyWith(dailyDigest: v);
    _save(kPrefDigest, v ? '1' : '0');
  }

  void setTextSize(TextSize t) {
    state = state.copyWith(textSize: t);
    _save(kPrefTextSize, t.name);
  }

  void toggleSource(String name) {
    final s = {...state.disabledSources};
    if (!s.remove(name)) s.add(name);
    state = state.copyWith(disabledSources: s);
    _save(kPrefDisabled, jsonEncode(s.toList()..sort()));
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
