import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_manager.dart';
import '../features/settings/domain/settings_controller.dart';
import 'router.dart';
import 'theme.dart';

class SheepSortApp extends ConsumerStatefulWidget {
  const SheepSortApp({super.key});

  @override
  ConsumerState<SheepSortApp> createState() => _SheepSortAppState();
}

class _SheepSortAppState extends ConsumerState<SheepSortApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final audio = ref.read(audioManagerProvider)..syncMusic(appVisible: true);
    _lifecycle = AppLifecycleListener(
      onHide: () => audio.syncMusic(appVisible: false),
      onShow: () => audio.syncMusic(appVisible: true),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(settingsProvider).theme;
    return MaterialApp(
      title: 'Sheep Sort',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: theme.mode,
      onGenerateRoute: Routes.onGenerate,
      // Large system text is honoured up to what the hand-drawn buttons can hold.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        // Clock and battery stay readable whatever the phone's own theme is.
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: child!,
        ),
      ),
    );
  }
}
