import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Overridden in `main` with the opened Hive box, and in tests with [MemoryStore].
final jsonStoreProvider = Provider<JsonStore>(
  (ref) => throw UnimplementedError('jsonStoreProvider must be overridden'),
);

/// Small versioned key/value store. Every value is a JSON object wrapped with the
/// schema it was written under. Unreadable entries count as absent.
abstract class JsonStore {
  static const schema = 1;

  String? readRaw(String key);
  Future<void> writeRaw(String key, String value);
  Future<void> delete(String key);

  /// Decodes [key] with [decode]; null if it is missing, corrupt or from a newer app.
  T? read<T>(String key, T Function(Map<String, dynamic>) decode) {
    final raw = readRaw(key);
    if (raw == null) return null;
    try {
      final wrapped = jsonDecode(raw) as Map<String, dynamic>;
      final version = wrapped['schema'] as int;
      if (version > schema) return null;
      return decode(_migrate(wrapped['data'] as Map<String, dynamic>, version));
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Ignoring unreadable save entry "$key": $error');
      }
      return null;
    }
  }

  Future<void> write(String key, Map<String, dynamic> data) =>
      writeRaw(key, jsonEncode({'schema': schema, 'data': data}));

  /// Upgrade steps go here when [schema] is raised.
  Map<String, dynamic> _migrate(Map<String, dynamic> data, int from) => data;
}

class HiveJsonStore extends JsonStore {
  HiveJsonStore._(this._box);

  final Box<String> _box;

  /// If the file cannot be opened (full disk, damaged storage) the game still
  /// starts, just without saving. The file itself is left alone for next time.
  static Future<JsonStore> open() async {
    try {
      await Hive.initFlutter();
      return HiveJsonStore._(await Hive.openBox<String>('sheep_sort'));
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Saves unavailable: $error');
      }
      return MemoryStore();
    }
  }

  @override
  String? readRaw(String key) => _box.get(key);

  @override
  Future<void> writeRaw(String key, String value) => _box.put(key, value);

  @override
  Future<void> delete(String key) => _box.delete(key);
}

class MemoryStore extends JsonStore {
  final entries = <String, String>{};

  @override
  String? readRaw(String key) => entries[key];

  @override
  Future<void> writeRaw(String key, String value) async => entries[key] = value;

  @override
  Future<void> delete(String key) async => entries.remove(key);
}
