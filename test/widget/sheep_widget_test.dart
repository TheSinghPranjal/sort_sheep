import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/sheep/domain/wool.dart';
import 'package:sort_sheep/features/sheep/presentation/sheep_pose.dart';
import 'package:sort_sheep/features/sheep/presentation/sheep_sprites.dart';

void main() {
  testWidgets('every wool colour has artwork for every pose', (tester) async {
    await tester.runAsync(() async {
      final sprites = await SheepSprites.load();
      for (final wool in Wool.values) {
        for (final pose in SheepPose.values) {
          final recorder = ui.PictureRecorder();
          sprites.draw(
            Canvas(recorder),
            const Rect.fromLTWH(0, 0, 36, 32),
            wool,
            pose,
          );
          final image = await recorder.endRecording().toImage(36, 32);
          final pixels = (await image.toByteData())!;
          final middle = (16 * 36 + 18) * 4 + 3;
          expect(
            pixels.getUint8(middle),
            255,
            reason: '${wool.name} ${pose.name}',
          );
        }
      }
    });
  });

  test('idle sheep blink, look around and eventually doze', () {
    Set<SheepPose> seen(double sinceTouch) => {
      for (var seed = 0; seed < 12; seed++)
        for (var t = 0.0; t < 60; t += .05)
          idlePose(t, seed, sinceTouch: sinceTouch),
    };
    expect(seen(0), {
      SheepPose.idle,
      SheepPose.blink,
      SheepPose.lookLeft,
      SheepPose.lookRight,
    });
    expect(seen(60), contains(SheepPose.sleeping));
  });
}
