import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sketch.dart';
import '../domain/settings_controller.dart';

Future<void> showSettings(
  BuildContext context, {
  VoidCallback? onHome,
  VoidCallback? onLevels,
}) => showDialog<void>(
  context: context,
  barrierColor: AppColors.of(context).barrier,
  builder: (_) => _SettingsDialog(onHome: onHome, onLevels: onLevels),
);

class _SettingsDialog extends ConsumerWidget {
  const _SettingsDialog({this.onHome, this.onLevels});

  final VoidCallback? onHome;
  final VoidCallback? onLevels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final control = ref.read(settingsProvider.notifier);
    final colors = AppColors.of(context);
    void leaveThen(VoidCallback go) {
      Navigator.pop(context);
      go();
    }

    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SketchPanel(
              seed: 12,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Settings',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      SketchButton.icon(
                        'close',
                        label: 'Close settings',
                        size: 22,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _Toggle(
                    'Sounds',
                    'sound',
                    settings.sound,
                    control.toggleSound,
                  ),
                  _Toggle(
                    'Music',
                    'music',
                    settings.music,
                    control.toggleMusic,
                  ),
                  _Toggle(
                    'Vibration',
                    'haptics',
                    settings.haptics,
                    control.toggleHaptics,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Theme',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final theme in ThemePreference.values) ...[
                        if (theme != ThemePreference.values.first)
                          const SizedBox(width: 8),
                        Expanded(
                          child: SketchButton(
                            label: 'Theme, ${theme.label}',
                            onPressed: () => control.setTheme(theme),
                            color: settings.theme == theme
                                ? colors.lightLeaf
                                : colors.cream,
                            seed: theme.index + 3,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 10,
                            ),
                            child: Center(
                              child: FittedBox(
                                child: Text(
                                  theme.label,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (onHome != null || onLevels != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (onLevels != null)
                          SketchButton.icon(
                            'map',
                            label: 'All levels',
                            size: 40,
                            color: colors.sky,
                            onPressed: () => leaveThen(onLevels!),
                          ),
                        if (onHome != null)
                          SketchButton.icon(
                            'home',
                            label: 'Home',
                            size: 40,
                            color: colors.lightLeaf,
                            onPressed: () => leaveThen(onHome!),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle(this.title, this.icon, this.on, this.onTap);

  final String title;
  final String icon;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: SketchButton(
        label: '$title, ${on ? 'on' : 'off'}',
        onPressed: onTap,
        color: on ? colors.lightLeaf : colors.cream,
        seed: title.length,
        child: Row(
          children: [
            SketchIcon('${icon}_${on ? 'on' : 'off'}', size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
            Text(
              on ? 'On' : 'Off',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
