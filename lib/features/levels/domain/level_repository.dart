import 'level_config.dart';

abstract interface class LevelRepository {
  int get levelCount;
  LevelConfig level(int levelId);
}
