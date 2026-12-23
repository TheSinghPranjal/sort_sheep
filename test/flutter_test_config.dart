import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uses the real fonts, so layout tests measure what players see.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'PatrickHand': 'PatrickHand-Regular',
    'FrederickaTheGreat': 'FrederickatheGreat-Regular',
    'Grandstander': 'Grandstander',
  };
  for (final MapEntry(key: family, value: file) in fonts.entries) {
    final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
  await testMain();
}
