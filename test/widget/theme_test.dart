import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/core/storage/json_store.dart';
import 'package:sort_sheep/core/theme/app_colors.dart';
import 'package:sort_sheep/features/settings/domain/settings_controller.dart';

import 'support.dart';

void main() {
  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

  testWidgets('theme choice applies at once and survives a relaunch', (
    tester,
  ) async {
    final store = await launchApp(tester);
    expect(shown(tester), Brightness.light);

    await tester.tap(button('Settings'));
    await settle(tester);
    await tester.tap(button('Theme, Dark'));
    await settle(tester);
    expect(shown(tester), Brightness.dark);

    await launchApp(tester, store: store);
    expect(shown(tester), Brightness.dark);

    await tester.tap(button('Settings'));
    await settle(tester);
    await tester.tap(button('Theme, Light'));
    await settle(tester);
    expect(shown(tester), Brightness.light);
  });

  testWidgets('System follows the phone while the app is open', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await launchApp(tester);
    await tester.tap(button('Settings'));
    await settle(tester);
    await tester.tap(button('Theme, System'));
    await settle(tester);
    expect(shown(tester), Brightness.light);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await settle(tester);
    expect(shown(tester), Brightness.dark);
  });

  test('lettering is readable on every button colour in both themes', () {
    for (final c in [AppColors.light, AppColors.dark]) {
      for (final fill in [
        c.paper, c.cream, c.butter, c.lightLeaf, c.sky, //
        c.shuffle, c.tallStone, c.gardenPink,
      ]) {
        final a = c.ink.computeLuminance(), b = fill.computeLuminance();
        final ratio = a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
        expect(ratio, greaterThan(3), reason: '$fill');
      }
    }
  });

  test('an unreadable settings entry falls back to the defaults', () {
    final store = MemoryStore()..entries['settings'] = '{"schema":1,"data":';
    final container = ProviderContainer(
      overrides: [jsonStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).theme, ThemePreference.light);
    expect(container.read(settingsProvider).sound, isTrue);
  });
}
