import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../gameplay/presentation/widgets/candy.dart';
import '../../home/presentation/glossy.dart';
import '../domain/level_config.dart';
import '../domain/level_progress_service.dart';

/// A sandy path over the lawn with one stepping stone per level. Only the visible part
/// is ever built, so thousands of levels cost no more than a screenful.
class LevelMapScreen extends ConsumerStatefulWidget {
  const LevelMapScreen({super.key});

  @override
  ConsumerState<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends ConsumerState<LevelMapScreen> {
  static const _titleHeight = 84.0;

  /// Sky, trees and hedge behind the title, below the status bar.
  static const _headerHeight = 132.0;

  late final List<_MapRow> _rows;
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final progress = ref.read(levelProgressProvider);
    _rows = _MapRow.layOut(progress.levelCount);

    // Open with the current level in view, a few rows below the top.
    var offset = 0.0;
    for (final row in _rows) {
      if (!row.isTitle && progress.highestUnlocked <= row.last) break;
      offset += _heightOf(row);
    }
    _scroll = ScrollController(
      initialScrollOffset: max(0, offset - 2 * _PathRow.height),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static double _heightOf(_MapRow row) =>
      row.isTitle ? _titleHeight : _PathRow.height;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(levelProgressProvider);
    final safe = MediaQuery.paddingOf(context);
    final top = safe.top + _headerHeight;
    // Dims the scenery only, so the levels stay easy to read.
    final night = AppColors.of(context).night;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _Lawn(_scroll)),
          Positioned.fill(child: ColoredBox(color: night)),
          Positioned.fill(
            // Keeps the scrollbar clear of the header too.
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: safe.copyWith(top: top)),
              child: Scrollbar(
                controller: _scroll,
                interactive: true,
                thickness: 8,
                radius: const Radius.circular(4),
                child: ListView.builder(
                  controller: _scroll,
                  padding: EdgeInsets.only(top: top, bottom: 40 + safe.bottom),
                  itemCount: _rows.length,
                  itemExtentBuilder: (i, _) =>
                      i < _rows.length ? _heightOf(_rows[i]) : null,
                  itemBuilder: (context, i) => Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: _rows[i].isTitle
                          ? _TierTitle(_rows[i])
                          : _PathRow(row: _rows[i], progress: progress),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: top,
            child: IgnorePointer(
              child: Image(
                image: const AssetImage('assets/images/game/map_top.webp'),
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                color: night,
                colorBlendMode: BlendMode.srcATop,
                excludeFromSemantics: true,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        heightFactor: 1,
                        child: LeafSign(
                          onBack: () => Navigator.maybePop(context),
                          child: const GlossyText('Levels', size: 26),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    CandyPanel(
                      radius: 40,
                      padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
                      child: Row(
                        children: [
                          const HomeImage('icon_star', size: 28),
                          const SizedBox(width: 6),
                          GlossyText(
                            '${progress.totalStars} / ${progress.levelCount * 3}',
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Endless grass that moves along with the levels on it.
class _Lawn extends StatelessWidget {
  const _Lawn(this.scroll);

  static const _tile = 624.0;

  final ScrollController scroll;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedBuilder(
      animation: scroll,
      builder: (_, child) {
        final offset = scroll.hasClients
            ? scroll.offset
            : scroll.initialScrollOffset;
        return Transform.translate(
          offset: Offset(0, -(offset % _tile)),
          child: child,
        );
      },
      child: LayoutBuilder(
        builder: (_, box) => OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: box.maxHeight + _tile,
          child: const RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/game/lawn.webp'),
                  alignment: Alignment.topCenter,
                  repeat: ImageRepeat.repeat,
                  scale: 2,
                ),
              ),
              child: SizedBox.expand(),
            ),
          ),
        ),
      ),
    ),
  );
}

/// One line of the map: the title of a tier, or up to four of its levels.
class _MapRow {
  const _MapRow(this.tier, this.first, this.last, this.index);

  static const perRow = 4;

  final LevelTier tier;

  /// Levels covered, inclusive. A title covers its whole tier.
  final int first;
  final int last;

  /// Position within the tier, from 0; -1 for the title.
  final int index;

  bool get isTitle => index < 0;

  static List<_MapRow> layOut(int levelCount) {
    final rows = <_MapRow>[];
    for (final tier in LevelTier.values) {
      final start = tier.firstLevel;
      if (start > levelCount) break;
      final isLast = tier.index == LevelTier.values.length - 1;
      final end = isLast
          ? levelCount
          : min(levelCount, LevelTier.values[tier.index + 1].firstLevel - 1);
      rows.add(_MapRow(tier, start, end, -1));
      for (var first = start; first <= end; first += perRow) {
        rows.add(
          _MapRow(
            tier,
            first,
            min(end, first + perRow - 1),
            (first - start) ~/ perRow,
          ),
        );
      }
    }
    return rows;
  }
}

class _TierTitle extends StatelessWidget {
  const _TierTitle(this.row);

  final _MapRow row;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _Bush(),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: GlossyPill(
              style: GlossyStyle.pink,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: GlossyText(
                '${row.tier.title}  ·  ${row.first}–${row.last}',
              ),
            ),
          ),
        ),
        Transform.flip(flipX: true, child: const _Bush()),
      ],
    ),
  );
}

class _Bush extends StatelessWidget {
  const _Bush();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 6),
    child: Image(
      image: AssetImage('assets/images/game/map_bush.webp'),
      width: 64,
      excludeFromSemantics: true,
    ),
  );
}

class _PathRow extends ConsumerWidget {
  const _PathRow({required this.row, required this.progress});

  static const height = 104.0;
  static const _stone = 66.0;

  final _MapRow row;
  final LevelProgress progress;

  /// Rows alternate direction, so the path winds. Relative to this row's box;
  /// a level of the next row lies below it.
  Offset _centre(int level, double width) {
    final i = level - row.tier.firstLevel;
    final line = i ~/ _MapRow.perRow;
    final along = i % _MapRow.perRow;
    final column = line.isEven ? along : _MapRow.perRow - 1 - along;
    return Offset(
      (column + .5) * width / _MapRow.perRow,
      // A little above the middle: the stars need room below.
      (line - row.index + .42) * height + sin(i * 1.9) * 9,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levels = ref.read(levelRepositoryProvider);
    final leadsOn =
        row.last < levels.levelCount && LevelTier.of(row.last + 1) == row.tier;
    return LayoutBuilder(
      builder: (context, box) => CustomPaint(
        painter: _PathPainter([
          for (var l = row.first; l <= row.last + (leadsOn ? 1 : 0); l++)
            _centre(l, box.maxWidth),
        ]),
        child: Stack(
          children: [
            for (var l = row.first; l <= row.last; l++)
              Positioned(
                left: _centre(l, box.maxWidth).dx - _stone / 2,
                top: _centre(l, box.maxWidth).dy - _stone / 2,
                width: _stone,
                child: _Stone(
                  level: l,
                  progress: progress,
                  isTall: levels.level(l).hedgeCapacity > 4,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  const _PathPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // A sandy track: grass shadow, edge, sand, then pale dashes.
    for (final (color, width, dy) in const [
      (Color(0x553E7A08), 30.0, 4.0),
      (Color(0xFFB9742F), 28.0, 0.0),
      (Color(0xFFFFD58A), 22.0, 0.0),
    ]) {
      canvas.drawPath(
        path.shift(Offset(0, dy)),
        paint
          ..color = color
          ..strokeWidth = width,
      );
    }
    paint
      ..color = const Color(0xFFFFF3CF)
      ..strokeWidth = 4;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 16) {
        final a = metric.getTangentForOffset(d)!.position;
        final b = metric
            .getTangentForOffset(min(metric.length, d + 7))!
            .position;
        canvas.drawLine(a, b, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.points.first != points.first;
}

class _Stone extends StatelessWidget {
  const _Stone({
    required this.level,
    required this.progress,
    required this.isTall,
  });

  final int level;
  final LevelProgress progress;

  /// Levels with tall hedges get a stone of another color.
  final bool isTall;

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.isUnlocked(level);
    final record = progress.records[level];
    final current = level == progress.highestUnlocked && record == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: _PathRow._stone,
          child: CandyButton(
            label:
                'Level $level, ${record != null
                    ? '${record.stars} stars'
                    : unlocked
                    ? 'not finished'
                    : 'locked'}',
            onPressed: unlocked
                ? () => Navigator.pushNamed(
                    context,
                    Routes.game,
                    arguments: level,
                  )
                : null,
            color: current
                ? CandyColor.butter
                : record != null
                ? CandyColor.leaf
                : isTall
                ? CandyColor.peach
                : unlocked
                ? CandyColor.cream
                : CandyColor.stone,
            radius: 33,
            fade: .75,
            padding: EdgeInsets.zero,
            child: Center(
              child: unlocked
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: GlossyText('$level', size: 26),
                      ),
                    )
                  : const CandyIcon('lock', size: 30),
            ),
          ),
        ),
        if (record != null)
          // On a tag of their own, clear of the flowers in the grass.
          Transform.translate(
            offset: const Offset(0, -7),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: CandyColor.cream.top,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: glossyInk, width: 1.6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        i < record.stars
                            ? const HomeImage('icon_star', size: 17)
                            : const CandyIcon('star_empty', size: 17),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
