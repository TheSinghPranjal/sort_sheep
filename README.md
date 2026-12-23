# Sheep Sort – A Woolly Garden Puzzle

Ball Sort with hand-drawn sheep and garden hedges. Flutter, fully offline.

| Task | Command |
|---|---|
| Run | `flutter run` |
| Unit and widget tests | `flutter test` |
| Play-through on a device | `flutter test integration_test -d <device>` |
| Render every screen to PNG | `flutter test tool/screenshots.dart --dart-define=OUT=build/screenshots` |
| Regenerate the 2000 levels (about 7 min) | `dart run tool/generate_levels.dart` |
| Redraw artwork | `python3 tool/art/generate_art.py` |
| Regenerate sounds | `python3 tool/audio/generate_audio.py` |

2000 levels, all proven solvable: groups of matching sheep hop together, hedges hold 4 to 10 sheep,
some levels hide colors ("shy sheep") and a few are timed. `tool/level_blueprint.csv` says what each level is like.

Design: [ARCHITECTURE.md](ARCHITECTURE.md). Artwork and audio: [ASSETS.md](ASSETS.md).

Release builds sign with the existing upload keystore from `android/key.properties`.
Keep `android/key.properties` and `upload-keystore.jks` off Git. iOS needs version 15 or later.
