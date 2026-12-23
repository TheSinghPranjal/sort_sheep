import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/json_store.dart';
import 'features/levels/data/asset_level_repository.dart';
import 'features/levels/domain/level_progress_service.dart';
import 'features/sheep/presentation/sheep_sprites.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in const [
      'PatrickHand',
      'FrederickatheGreat',
      'Grandstander',
    ]) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });

  final (store, levels, sprites, homeSprites) = await (
    HiveJsonStore.open(),
    AssetLevelRepository.load(),
    SheepSprites.load(),
    SheepSprites.loadHome(),
  ).wait;

  runApp(
    ProviderScope(
      overrides: [
        jsonStoreProvider.overrideWithValue(store),
        levelRepositoryProvider.overrideWithValue(levels),
        sheepSpritesProvider.overrideWithValue(sprites),
        homeSheepSpritesProvider.overrideWithValue(homeSprites),
      ],
      child: const SheepSortApp(),
    ),
  );
}
