import 'package:material_ui/material_ui.dart';

void chamber(Canvas canvas, Size size) {
  canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xff0e1013));
}

/// A particle marker: a flat dot with a thin light rim.
void bead(Canvas c, Offset p, double r, Color tint) {
  c.drawCircle(p, r, Paint()..color = tint);
  c.drawCircle(
    p,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x66ffffff),
  );
}

/// Marks a vertex or interaction point with a ring.
void flare(Canvas c, Offset p, Color tint, double r) {
  c.drawCircle(
    p,
    r * .7,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = tint.withValues(alpha: .6),
  );
}

class Playback extends StatelessWidget {
  const Playback(this.clock, this.label, {super.key});
  final AnimationController clock;
  final String label;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: clock,
    builder: (context, _) => Row(
      children: [
        IconButton(
          tooltip: clock.isAnimating ? 'Pause' : 'Play',
          onPressed: () {
            if (clock.isAnimating) {
              clock.stop();
              clock.value = clock.value;
            } else {
              clock.forward(from: clock.value == 1 ? 0 : clock.value);
            }
          },
          icon: Icon(clock.isAnimating ? Icons.pause : Icons.play_arrow),
        ),
        Expanded(
          child: Slider(value: clock.value, onChanged: (v) => clock.value = v),
        ),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    ),
  );
}
