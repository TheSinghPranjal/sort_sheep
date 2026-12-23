import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/json_store.dart';

enum ThemePreference {
  light,
  dark,
  system;

  ThemeMode get mode => switch (this) {
    light => ThemeMode.light,
    dark => ThemeMode.dark,
    system => ThemeMode.system,
  };

  String get label => switch (this) {
    light => 'Light',
    dark => 'Dark',
    system => 'System',
  };

  static ThemePreference parse(Object? raw) => switch (raw) {
    'dark' => dark,
    'system' => system,
    _ => light,
  };
}

class AppSettings {
  const AppSettings({
    this.sound = true,
    this.music = true,
    this.haptics = true,
    this.theme = ThemePreference.light,
  });

  final bool sound;
  final bool music;
  final bool haptics;
  final ThemePreference theme;

  AppSettings copyWith({
    bool? sound,
    bool? music,
    bool? haptics,
    ThemePreference? theme,
  }) => AppSettings(
    sound: sound ?? this.sound,
    music: music ?? this.music,
    haptics: haptics ?? this.haptics,
    theme: theme ?? this.theme,
  );
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  static const _key = 'settings';

  @override
  AppSettings build() =>
      ref
          .read(jsonStoreProvider)
          .read(
            _key,
            (j) => AppSettings(
              sound: j['sound'] as bool,
              music: j['music'] as bool,
              haptics: j['haptics'] as bool,
              theme: ThemePreference.parse(j['theme']),
            ),
          ) ??
      const AppSettings();

  void toggleSound() => _set(state.copyWith(sound: !state.sound));
  void toggleMusic() => _set(state.copyWith(music: !state.music));
  void toggleHaptics() => _set(state.copyWith(haptics: !state.haptics));
  void setTheme(ThemePreference theme) => _set(state.copyWith(theme: theme));

  void _set(AppSettings next) {
    state = next;
    ref.read(jsonStoreProvider).write(_key, {
      'sound': next.sound,
      'music': next.music,
      'haptics': next.haptics,
      'theme': next.theme.name,
    });
  }
}
