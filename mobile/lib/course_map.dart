import 'package:material_ui/material_ui.dart';

class CourseTrail extends StatelessWidget {
  const CourseTrail(this.stops, this.open, {super.key});
  final List<({int index, String name, bool complete, bool current})> stops;
  final ValueChanged<int> open;
  static const symbols = [
    Icons.bolt,
    Icons.grain,
    Icons.light_mode_outlined,
    Icons.hourglass_bottom,
    Icons.swap_horiz,
    Icons.blur_on,
    Icons.track_changes,
    Icons.sensors,
    Icons.scatter_plot,
    Icons.replay,
    Icons.speed,
    Icons.timer_outlined,
    Icons.rotate_right,
    Icons.memory,
    Icons.scatter_plot,
    Icons.layers,
  ];
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final height = 112.0 * MediaQuery.textScalerOf(context).scale(14) / 14;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: CustomPaint(
          painter: _TrailPainter(
            stops.map((s) => s.complete).toList(),
            colors.outlineVariant,
            colors.primary,
          ),
          child: Column(
            children: [
              for (final (i, s) in stops.indexed)
                Semantics(
                  button: true,
                  label:
                      '${s.name}. ${s.complete
                          ? "Completed, review"
                          : s.current
                          ? "Current lesson"
                          : "Open lesson"}',
                  excludeSemantics: true,
                  onTap: () => open(s.index),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => open(s.index),
                    child: SizedBox(
                      height: height,
                      child: Row(
                        textDirection: i.isEven
                            ? TextDirection.ltr
                            : TextDirection.rtl,
                        children: [
                          Expanded(
                            child: Center(
                              child: Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.scaffoldBackgroundColor,
                                  border: Border.all(
                                    color: s.current
                                        ? colors.primary
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                padding: const EdgeInsets.all(5),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: s.complete
                                        ? colors.onSurface
                                        : s.current
                                        ? colors.primary
                                        : colors.surface,
                                    border: Border.all(
                                      color: s.complete || s.current
                                          ? Colors.transparent
                                          : colors.outlineVariant,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: s.current
                                            ? colors.primary.withValues(
                                                alpha: .55,
                                              )
                                            : colors.outlineVariant,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    s.complete ? Icons.check : symbols[s.index],
                                    size: 30,
                                    color: s.complete
                                        ? colors.surface
                                        : s.current
                                        ? colors.onPrimary
                                        : colors.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: i.isEven
                                  ? CrossAxisAlignment.start
                                  : CrossAxisAlignment.end,
                              children: [
                                Text(
                                  s.complete
                                      ? 'REVIEW'
                                      : s.current
                                      ? 'START HERE'
                                      : 'LESSON ${s.index + 1}',
                                  style: theme.textTheme.labelSmall!.copyWith(
                                    color: colors.primary,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  s.name,
                                  textAlign: i.isEven
                                      ? TextAlign.left
                                      : TextAlign.right,
                                  style: theme.textTheme.titleMedium!.copyWith(
                                    fontWeight: FontWeight.w600,
                                    height: 1.16,
                                  ),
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
        ),
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  _TrailPainter(this.done, this.line, this.accent);
  final List<bool> done;
  final Color line, accent;
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height / done.length;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < done.length - 1; i++) {
      final x = size.width * (i.isEven ? 0.25 : .75), y = (i + .5) * h;
      final other = size.width - x;
      final path = Path()
        ..moveTo(x, y)
        ..cubicTo(x, y + h * .76, other, y + h * .24, other, y + h);
      canvas.drawPath(path, pen..color = done[i] ? accent : line);
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => true;
}
