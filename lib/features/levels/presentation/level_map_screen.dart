import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sketch.dart';
import '../domain/level_config.dart';
import '../domain/level_progress_service.dart';

/// A long garden path with one stepping stone per level. Only the visible part
/// is ever built, so thousands of levels cost no more than a screenful.
class LevelMapScreen extends ConsumerStatefulWidget {
  const LevelMapScreen({super.key});

  @override
  ConsumerState<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends ConsumerState<LevelMapScreen> {
  static const _titleHeight = 76.0;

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
    final text = Theme.of(context).textTheme;
    final progress = ref.watch(levelProgressProvider);

    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.cream,
          image: DecorationImage(
            image: const AssetImage('assets/images/backgrounds/paper.webp'),
            repeat: ImageRepeat.repeat,
            colorFilter: dark
                ? ColorFilter.mode(colors.cream, BlendMode.multiply)
                : null,
            opacity: dark ? .35 : 1,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    SketchButton.icon(
                      'back',
                      label: 'Back',
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text('Levels', style: text.headlineMedium)),
                    const SketchIcon('star'),
                    const SizedBox(width: 6),
                    Text(
                      '${progress.totalStars} / ${progress.levelCount * 3}',
                      style: text.titleMedium,
                    ),
                    const SizedBox(width: 6),
                  ],
                ),
              ),
              Expanded(
                child: Scrollbar(
                  controller: _scroll,
                  interactive: true,
                  thickness: 8,
                  radius: const Radius.circular(4),
                  child: ListView.builder(
                    controller: _scroll,
                    padding: EdgeInsets.only(
                      bottom: 40 + MediaQuery.paddingOf(context).bottom,
                    ),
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
            ],
          ),
        ),
      ),
    );
  }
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
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SketchPanel(
        color: AppColors.of(context).lightLeaf,
        seed: row.tier.index + 2,
        child: Text(
          '${row.tier.title}  ·  ${row.first}–${row.last}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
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
        ], AppColors.of(context).wood),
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
  const _PathPainter(this.points, this.color);

  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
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
  bool shouldRepaint(_PathPainter old) =>
      old.points.first != points.first || old.color != color;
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
    final colors = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: _PathRow._stone,
          child: SketchButton(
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
                ? colors.butter
                : record != null
                ? colors.lightLeaf
                : isTall
                ? colors.tallStone
                : colors.paper,
            radius: 33,
            seed: level,
            padding: EdgeInsets.zero,
            child: Center(
              child: unlocked
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$level',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    )
                  : const SketchIcon('lock', size: 26),
            ),
          ),
        ),
        if (record != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                SketchIcon(i < record.stars ? 'star' : 'star_empty', size: 18),
            ],
          ),
      ],
    );
  }
}
