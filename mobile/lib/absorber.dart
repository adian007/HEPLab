import 'optics.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'field.dart';

class Absorber extends StatefulWidget {
  const Absorber(this.engine, this.start, {super.key});
  final FieldEngine engine;
  final int start;
  @override
  State<Absorber> createState() => _AbsorberState();
}

class _AbsorberState extends State<Absorber>
    with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
    value: 1,
  );
  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  late int mode = widget.start;
  int energy = 4, depth = 80, seed = 1;
  double yaw = .36, tilt = .48;
  late Json event = compute();
  Json compute() =>
      widget.engine.cascade(mode, mode == 2 ? 10 : energy, depth, seed);
  void change(VoidCallback f) => setState(() {
    f();
    event = compute();
    clock.value = 1;
  });
  @override
  Widget build(BuildContext context) {
    final nuclear = mode == 2;
    final title = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Silicon absorber', style: title.headlineSmall),
        const SizedBox(height: 16),
        Sheet([
          Wrap(
            spacing: 8,
            children: [
              for (final (i, label) in ['Electron', 'Photon', 'Proton'].indexed)
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(label),
                  selected: mode == i,
                  onSelected: (_) => change(() => mode = i),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: GestureDetector(
              onPanUpdate: (d) => setState(() {
                yaw += d.delta.dx * .012;
                tilt += d.delta.dy * .012;
              }),
              child: CustomPaint(
                size: const Size(double.infinity, 280),
                painter: BeamScene(event, yaw, tilt, clock),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Playback(clock, 'Depth'),
          AnimatedBuilder(
            animation: clock,
            builder: (context, _) {
              final front = depth * clock.value;
              final seen = (event['segments'] as List)
                  .where(
                    (row) =>
                        row[1][0] * 100 <= front + 1e-8 &&
                        (nuclear
                            ? row[3] == true
                            : row[2] == 'gamma' &&
                                  row[1][0] * 100 < depth - 1e-8 &&
                                  row[3] != true),
                  )
                  .length;
              return Reading(
                '${front.toStringAsFixed(1)} cm',
                nuclear ? '$seen interactions' : '$seen conversions',
              );
            },
          ),
          Text(
            nuclear
                ? '100 protons · dots mark first interactions'
                : 'Blue leptons · white photons',
            style: title.bodySmall,
          ),
          Text('Drag to rotate the absorber', style: title.bodySmall),
          const Divider(),
          if (nuclear) ...[
            Reading('Interacted', '${event["interactions"]} / 100'),
            Reading(
              'Expected probability',
              '${(100 * event["probability"]).toStringAsFixed(1)}%',
            ),
          ] else ...[
            Reading('Pair conversions', '${event["conversions"]}'),
            Reading('Absorbed', '${event["absorbed_gev"]} GeV'),
            Reading('Escaped', '${event["leakage_gev"]} GeV'),
          ],
        ]),
        Sheet(heading: 'Beam settings', [
          if (!nuclear) ...[
            Reading('Energy', '$energy GeV'),
            Slider(
              value: energy.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              onChanged: (v) => change(() => energy = v.round()),
            ),
          ],
          Reading('Depth', '$depth cm'),
          Slider(
            value: depth.toDouble(),
            min: 5,
            max: 150,
            divisions: 145,
            onChanged: (v) => change(() => depth = v.round()),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.refresh),
            onPressed: () => change(() => seed = (seed + 1) % 4294967296),
            label: Text('New trial   ·   Seed $seed'),
          ),
        ]),
        Sheet(heading: 'How to read this model', [
          Text(
            nuclear
                ? 'A 10 GeV proton beam crosses silicon with a constant interaction length of 46.52 cm. Compare the observed fraction with 1 − exp(−x/λ). Tracks stop at the first inelastic interaction. Reaction products are not simulated.'
                : 'In this Heitler model a lepton radiates a photon or a photon converts into a pair every 9.37 cm. Daughters split energy equally. Below 40.19 MeV the next full step absorbs the particle. Angles are illustrative. A new seed rotates branches without changing the energy budget.',
          ),
          const SizedBox(height: 12),
          const Text(
            'PDG silicon material parameters · educational simulation',
          ),
        ]),
      ],
    );
  }
}

class BeamScene extends CustomPainter {
  BeamScene(this.event, this.yaw, this.tilt, this.clock)
    : super(repaint: clock);
  final Animation<double> clock;
  final Json event;
  final double yaw, tilt;
  @override
  void paint(Canvas canvas, Size size) {
    chamber(canvas, size);
    final length = event['config']['depth_cm'] * .01;

    final c = cos(yaw), s = sin(yaw), u = cos(tilt), v = sin(tilt);
    final scale = min(
      size.width * .89 / (length * c.abs() + .16 * s.abs()),
      size.height *
          .87 /
          (length * (s * v).abs() + .16 * ((v * c).abs() + u.abs())),
    );
    Offset project(List p) {
      final x = p[0] - length / 2, y = p[1], z = p[2];
      return Offset(
            (c * x - s * y) * scale,
            (v * (s * x + c * y) - u * z) * scale,
          ) +
          size.center(Offset.zero);
    }

    final front = length * clock.value;
    Path plane(double x) => Path()
      ..addPolygon([
        project([x, -.08, -.08]),
        project([x, .08, -.08]),
        project([x, .08, .08]),
        project([x, -.08, .08]),
      ], true);
    for (double x = 0; x < length; x += .09370) {
      canvas.drawPath(plane(x), Paint()..color = const Color(0x0c9db4d8));
      canvas.drawPath(
        plane(x),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x398a9ab5),
      );
    }
    if (clock.value < 1) {
      canvas.drawPath(plane(front), Paint()..color = const Color(0x284c8dff));
      canvas.drawPath(
        plane(front),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xcc7fb0ff),
      );
    }
    final border = Paint()..color = const Color(0x707d8592);
    for (final y in [-.08, .08]) {
      for (final z in [-.08, .08]) {
        canvas.drawLine(project([0.0, y, z]), project([length, y, z]), border);
        for (final x in [0.0, length]) {
          canvas.drawLine(project([x, y, z]), project([x, -y, z]), border);
          canvas.drawLine(project([x, y, z]), project([x, y, -z]), border);
        }
      }
    }
    final grid = Paint()..color = const Color(0x307d8592);
    for (double x = .09370; x < length; x += .09370) {
      canvas.drawLine(project([x, -.08, -.08]), project([x, .08, -.08]), grid);
      canvas.drawLine(project([x, .08, -.08]), project([x, .08, .08]), grid);
    }
    final pen = Paint();
    for (final row in event['segments']) {
      final double x0 = row[0][0], x1 = row[1][0];
      if (x0 >= front) {
        continue;
      }
      final start = project(row[0]);
      final end = Offset.lerp(
        start,
        project(row[1]),
        ((front - x0) / (x1 - x0)).clamp(0.0, 1.0),
      )!;
      final proton = row[2] == 'p';
      pen
        ..strokeWidth = (proton ? 0.8 : 1.5)
        ..color = Color(
          proton
              ? 0x608b93a0
              : row[2] == 'gamma'
              ? 0xcce8f0ff
              : 0xbb4c8dff,
        );
      if (!proton) {
        canvas.drawLine(
          start,
          end,
          Paint()
            ..strokeWidth = 4
            ..color = pen.color.withValues(alpha: .12),
        );
      }
      canvas.drawLine(start, end, pen);
      if (front < x1) {
        canvas.drawCircle(end, 1.8, Paint()..color = Colors.white);
        continue;
      }
      if (!proton && row[3]) {
        flare(canvas, end, const Color(0xff4c8dff), 5);
      }
      if (!proton && row[2] == 'gamma' && !row[3] && x1 < length) {
        bead(canvas, end, 2.1, const Color(0xffe8f0ff));
      }
      if (row[3] && proton) {
        flare(canvas, end, const Color(0xff4c8dff), 8);
        bead(canvas, end, 2.6, const Color(0xff4c8dff));
      }
    }
  }

  @override
  bool shouldRepaint(BeamScene old) =>
      old.event != event || old.yaw != yaw || old.tilt != tilt;
}
