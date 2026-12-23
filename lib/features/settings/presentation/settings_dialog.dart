import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../gameplay/presentation/widgets/candy.dart';
import '../../home/presentation/glossy.dart';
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
            child: CandyPanel(
              radius: 34,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: GlossyText('Settings', size: 30),
                        ),
                      ),
                      CandyRoundButton(
                        icon: const CandyIcon('close', size: 22),
                        label: 'Close settings',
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
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: GlossyText('Theme'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final theme in ThemePreference.values) ...[
                        if (theme != ThemePreference.values.first)
                          const SizedBox(width: 8),
                        Expanded(
                          child: CandyButton(
                            label: 'Theme, ${theme.label}',
                            onPressed: () => control.setTheme(theme),
                            color: settings.theme == theme
                                ? CandyColor.leaf
                                : CandyColor.stone,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 10,
                            ),
                            child: Center(
                              child: FittedBox(
                                child: GlossyText(theme.label, size: 16),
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
                          CandyRoundButton(
                            icon: const HomeImage('icon_map', size: 40),
                            label: 'All levels',
                            color: CandyColor.sky,
                            onPressed: () => leaveThen(onLevels!),
                          ),
                        if (onHome != null)
                          CandyRoundButton(
                            icon: const CandyIcon('home', size: 40),
                            label: 'Home',
                            color: CandyColor.leaf,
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: CandyButton(
      label: '$title, ${on ? 'on' : 'off'}',
      onPressed: onTap,
      color: on ? CandyColor.leaf : CandyColor.stone,
      padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
      child: Row(
        children: [
          CandyIcon('${icon}_${on ? 'on' : 'off'}', size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: GlossyText(title),
            ),
          ),
          GlossyText(on ? 'On' : 'Off'),
        ],
      ),
    ),
  );
}
