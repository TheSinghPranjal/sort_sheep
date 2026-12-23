import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/domain/settings_controller.dart';

enum Sfx {
  bleat('sheep/bleat'),
  hop('sheep/hop'),
  land('sheep/land'),
  rustle('nature/rustle'),
  gateOpen('nature/gate_open'),
  gateClose('nature/gate_close'),
  bloom('nature/bloom'),
  click('ui/click'),
  invalid('ui/invalid'),
  win('celebration/win');

  const Sfx(this._file);

  final String _file;
  String get asset => 'audio/$_file.wav';
}

enum Haptic { selection, move, invalid, hedgeComplete, puzzleComplete }

/// Plays sound and haptics, honouring the player's settings.
abstract interface class AudioManager {
  void play(Sfx sfx);
  void haptic(Haptic haptic);

  /// Starts or stops the music to match the settings and app visibility.
  void syncMusic({bool? appVisible});
}

final audioManagerProvider = Provider<AudioManager>((ref) {
  final manager = DeviceAudioManager(() => ref.read(settingsProvider));
  ref.listen(settingsProvider, (_, _) => manager.syncMusic());
  ref.onDispose(manager.dispose);
  return manager;
});

class DeviceAudioManager implements AudioManager {
  DeviceAudioManager(this._settings);

  static const _theme = 'audio/celebration/garden_theme.wav';

  final AppSettings Function() _settings;
  final _pools = <Sfx, Future<AudioPool>>{};
  late final Future<AudioPlayer> _music = _createMusic();
  var _visible = true;

  // Never takes over the device: "ambient" obeys the silent switch and mixes with
  // other apps, and on Android no audio focus is requested.
  static final _context = AudioContext(
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
      options: const {},
    ),
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  Future<AudioPlayer> _createMusic() async {
    final player = AudioPlayer()
      // Polls every frame for a progress bar nobody shows.
      ..positionUpdater = null;
    await player.setAudioContext(_context);
    await player.setReleaseMode(ReleaseMode.loop);
    await player.setVolume(.45);
    await player.setSource(AssetSource(_theme));
    return player;
  }

  @override
  void play(Sfx sfx) {
    if (!_settings().sound) return;
    _quietly(() async {
      final pool = await (_pools[sfx] ??= AudioPool.create(
        source: AssetSource(sfx.asset),
        maxPlayers: 3,
        audioContext: _context,
      ));
      await pool.start();
    });
  }

  @override
  void syncMusic({bool? appVisible}) {
    _visible = appVisible ?? _visible;
    _quietly(() async {
      final player = await _music;
      // Read the wish after the await, so the latest call wins.
      if (_visible && _settings().music) {
        await player.resume();
      } else {
        await player.pause();
      }
    });
  }

  @override
  void haptic(Haptic haptic) {
    if (!_settings().haptics) return;
    _quietly(
      () => switch (haptic) {
        Haptic.selection => HapticFeedback.selectionClick(),
        Haptic.move => HapticFeedback.lightImpact(),
        Haptic.invalid => HapticFeedback.mediumImpact(),
        Haptic.hedgeComplete => HapticFeedback.mediumImpact(),
        Haptic.puzzleComplete => HapticFeedback.heavyImpact(),
      },
    );
  }

  void dispose() {
    _quietly(() async => (await _music).dispose());
    for (final pool in _pools.values) {
      _quietly(() async => (await pool).dispose());
    }
  }

  /// Sound is a nicety: a device that cannot play it must not break the game.
  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Audio unavailable: $error');
      }
    }
  }
}

class SilentAudioManager implements AudioManager {
  final played = <Sfx>[];
  final haptics = <Haptic>[];

  @override
  void play(Sfx sfx) => played.add(sfx);
  @override
  void haptic(Haptic haptic) => haptics.add(haptic);
  @override
  void syncMusic({bool? appVisible}) {}
}
