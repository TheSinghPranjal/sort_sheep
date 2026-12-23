import 'package:flutter/material.dart' hide Decoration;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/garden_controller.dart';

/// The painted garden with the player's decorations in it.
class GardenScene extends ConsumerWidget {
  const GardenScene({
    super.key,
    this.calm = false,
    this.editable = false,
    this.background,
  });

  /// Softens everything, so a puzzle in front stays easy to read.
  final bool calm;

  /// Lets decorations be dragged around.
  final bool editable;

  /// Replaces the painted garden behind the decorations.
  final Widget? background;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placed = [
      for (final e in ref.watch(gardenProvider).entries)
        if (e.value.visible) e,
    ]..sort((a, b) => a.value.position.dy.compareTo(b.value.position.dy));

    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final landscape = size.width > size.height;
        final unit = landscape ? size.height * .8 : size.width;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child:
                  background ??
                  Image.asset(
                    'assets/images/backgrounds/garden_${landscape ? 'landscape' : 'portrait'}.webp',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
            ),
            for (final e in placed)
              _Item(
                key: ValueKey(e.key),
                decoration: e.key,
                position: e.value.position,
                width: unit * e.key.width,
                scene: size,
                editable: editable,
                faint: calm,
                vivid: background != null,
              ),
            if (calm)
              Positioned.fill(
                child: ColoredBox(color: AppColors.of(context).gardenScrim),
              )
            else if (background == null)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: AppColors.of(context).night),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Doubles saturation and lifts brightness a little; alpha is untouched.
const _vividMatrix = <double>[
  1.96, -.79, -.08, 0, 0, //
  -.23, 1.4, -.08, 0, 0, //
  -.23, -.79, 2.11, 0, 0, //
  0, 0, 0, 1, 0,
];

class _Item extends ConsumerStatefulWidget {
  const _Item({
    super.key,
    required this.decoration,
    required this.position,
    required this.width,
    required this.scene,
    required this.editable,
    required this.faint,
    required this.vivid,
  });

  final Decoration decoration;
  final Offset position;
  final double width;
  final Size scene;
  final bool editable;
  final bool faint;

  /// Richer colours, to sit in a brighter scene.
  final bool vivid;

  @override
  ConsumerState<_Item> createState() => _ItemState();
}

class _ItemState extends ConsumerState<_Item> {
  /// Where it is being dragged; saved once on release.
  Offset? _dragged;

  @override
  Widget build(BuildContext context) {
    final at = _dragged ?? widget.position;
    Widget image = Image.asset(
      'assets/images/decorations/${widget.decoration.asset}.webp',
      width: widget.width,
      opacity: widget.faint ? const AlwaysStoppedAnimation(.5) : null,
      semanticLabel: widget.decoration.title,
    );
    if (widget.vivid) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.matrix(_vividMatrix),
        child: image,
      );
    }
    return Positioned(
      left: at.dx * widget.scene.width - widget.width / 2,
      bottom: (1 - at.dy) * widget.scene.height,
      child: !widget.editable
          ? image
          : GestureDetector(
              onPanStart: (_) => setState(() => _dragged = widget.position),
              onPanUpdate: (d) => setState(() {
                _dragged =
                    _dragged! +
                    Offset(
                      d.delta.dx / widget.scene.width,
                      d.delta.dy / widget.scene.height,
                    );
              }),
              onPanEnd: (_) {
                ref
                    .read(gardenProvider.notifier)
                    .move(widget.decoration, _dragged!);
                setState(() => _dragged = null);
              },
              child: AnimatedScale(
                scale: _dragged == null ? 1 : 1.08,
                duration: const Duration(milliseconds: 120),
                child: image,
              ),
            ),
    );
  }
}
