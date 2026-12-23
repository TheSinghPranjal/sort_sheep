import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/level_config.dart';
import '../domain/level_repository.dart';

/// Levels bundled with the app. The file is read once at launch; each level is
/// unpacked the first time it is asked for.
class AssetLevelRepository implements LevelRepository {
  AssetLevelRepository(this._entries);

  factory AssetLevelRepository.fromJsonString(String source) =>
      AssetLevelRepository(
        (jsonDecode(source) as Map<String, dynamic>)['levels'] as List,
      );

  static const path = 'assets/data/levels/levels.json';

  static Future<AssetLevelRepository> load() async =>
      AssetLevelRepository.fromJsonString(await rootBundle.loadString(path));

  final List<dynamic> _entries;
  final _unpacked = <int, LevelConfig>{};

  @override
  int get levelCount => _entries.length;

  @override
  LevelConfig level(int levelId) => _unpacked.putIfAbsent(
    levelId,
    () => LevelConfig.fromEntry(levelId, _entries[levelId - 1] as List),
  );
}
