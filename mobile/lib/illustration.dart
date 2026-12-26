import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'tracker.dart';
import 'field.dart';
import 'absorber.dart';
import 'optics.dart';

const guides = {
  'atom': 'Eight blue protons and eight white neutrons form this oxygen nucleus. The pale points represent an electron cloud. Rotate the view to see why one projection can hide particles. The cloud shows possible locations, not circular electron paths.',
  'isotopes': 'Watch two red neutrons join a six-proton nucleus in this counting diagram. Carbon-12 and carbon-14 have the same chemical identity. The extra neutrons change nuclear stability. The animation compares compositions, not a capture reaction.',
  'light': 'The outer surface represents a higher energy level. Scrub forward to the transition and follow the outgoing pulse. Surface size is symbolic. The energy difference sets the photon frequency, not the size of the drawing.',
  'decay': 'Each bead represents one nucleus. Scrub through three half-lives. The display shows expected survivors from 64 initial nuclei. A real sample follows a random sequence and need not halve exactly.',
  'beta': 'Watch one white neutron become a blue proton. The red and violet markers represent the outgoing electron and antineutrino. Count the nucleons before and after. Directions and sizes are schematic.',
  'attenuation': 'The blue vertices mark first interactions in 47 cm of silicon. Stop halfway and compare the density of vertices near the front and rear. Fewer unscattered protons reach the rear even though the material is uniform.',
  'field': 'Rotate until the circular projection is visible. The force stays perpendicular to velocity, so a static magnetic field turns the particle without changing its energy. Reverse charge in the lab to check the direction.',
  'signal': 'Pause when the track crosses a cylinder. The sensor can receive energy even if its signal falls below threshold. Look for grey rejected crossings and compare them with the recorded white ones.',
  'shower': 'Follow the incoming photon to the first pair. Each charged branch can radiate another photon. Branches stop growing once their energy falls below the cutoff or they leave the block. Playback advances in depth.',
  'replay': 'The white markers use the same seeded trial every time you press play. Scrub back to one crossing. Its location is independent of the camera angle. In the lab, change the seed to compare a different event.',
  'momentum': 'Trace the moving marker at equal time intervals. A magnetic field bends the track without accelerating the particle along its direction of motion. Use the speed reading in Tracker to compare masses at fixed momentum.',
  'time': 'Follow the marker along the helix. The display advances in equal lab-time steps. A clock travelling with the particle would accumulate less time. The animation does not sample a decay.',
  'helix': 'Turn this coil edge-on to see the axial advance. Look down the field axis and successive turns overlap. The same 3D track can therefore look circular in a detector projection.',
  'loss': 'The track deposits energy at each crossing. An oblique track travels farther through a thin sensor than a perpendicular one. Compare trial and mean energy loss after changing the launch direction.',
  'scatter': 'Small changes of direction accumulate between layers. Here the blue track includes scattering, the grey reference is vacuum. The deflections are drawn to scale and can be difficult to see. Compare different seeds in Tracker.',
  'depth': 'The moving plane marks depth, not elapsed time. Count how many branches cross it near the entrance and near the exit. Shortening the block can let energy escape before the cascade ends.',
};

class Illustration extends StatefulWidget {
  const Illustration(this.id, this.engine, {super.key});
  final String id;
  final FieldEngine engine;
  @override
  State<Illustration> createState() => _IllustrationState();
}

class _IllustrationState extends State<Illustration>
    with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
    value: 1,
  );
  double yaw = .45, tilt = .4;
  Json? event, reference;
  @override
  void initState() {
    super.initState();
    final id = widget.id;
    if (['attenuation', 'shower', 'depth'].contains(id)) {
      final proton = id == 'attenuation';
      event = widget.engine.cascade(
        proton ? 2 : 1,
        proton ? 10 : 4,
        proton ? 47 : 80,
        42,
      );
    } else if (!['atom', 'isotopes', 'light', 'decay', 'beta'].contains(id)) {
      final silicon = ['loss', 'signal', 'scatter', 'replay'].contains(id);
      final spiral = id == 'helix';
      event = widget.engine.track(
        spiral ? 0.35 : .5,
        spiral ? 3.8 : 1,
        -1,
        spiral ? 6 : 4,
        spiral ? 0.35 : .25,
        13,
        sensor: silicon
            ? {
                'um': id == 'scatter' ? 1000 : 300,
                'threshold': id == 'signal' ? 125 : 40,
                'seed': 42,
                'scatter': true,
                'fluctuate': true,
              }
            : null,
      );
      if (id == 'scatter') {
        reference = widget.engine.track(.5, 1, -1, 4, .25, 13);
      }
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = event;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: GestureDetector(
            onPanUpdate: (d) => setState(() {
              yaw += d.delta.dx * .014;
              tilt += d.delta.dy * .014;
            }),
            child: RepaintBoundary(
              child: CustomPaint(
                size: const Size(double.infinity, 225),
                painter: data == null
                    ? Nucleus(widget.id, yaw, tilt, clock)
                    : data.containsKey('segments')
                    ? BeamScene(data, yaw, tilt, clock)
                    : Scene(
                        data,
                        reference,
                        clock,
                        yaw,
                        tilt,
                        1,
                        data['config']['sensor'] != null,
                      ),
              ),
            ),
          ),
        ),
        Playback(clock, 'Drag to rotate'),
        AnimatedBuilder(
          animation: clock,
          builder: (context, _) {
            final t = clock.value;
            final text = switch (widget.id) {
              'decay' =>
                '${(t * 3).toStringAsFixed(2)} half-lives   ·   ${(64 * pow(.5, t * 3)).toStringAsFixed(1)} expected survivors',
              'beta' =>
                t < .45
                    ? 'Carbon-14   ·   6 p   8 n'
                    : 'Nitrogen-14   ·   7 p   7 n',
              'atom' => 'Oxygen-16   ·   8 p   8 n',
              'light' =>
                t < .35
                    ? 'Excited state'
                    : t < .6
                    ? 'Transition'
                    : 'Lower level   ·   photon emitted',
              'isotopes' =>
                t == 1
                    ? 'Carbon-14   ·   6 p   8 n'
                    : 'Carbon-12   ·   two neutrons highlighted',
              _ =>
                data!.containsKey('segments')
                    ? 'Depth   ${(t * data["config"]["depth_cm"]).toStringAsFixed(1)} cm'
                    : 'Lab time   ${(t * data["flight_ns"]).toStringAsFixed(2)} ns',
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(text, style: Theme.of(context).textTheme.titleSmall),
            );
          },
        ),
        Text(guides[widget.id]!),
      ],
    );
  }
}

class Nucleus extends CustomPainter {
  Nucleus(this.id, this.yaw, this.tilt, this.clock) : super(repaint: clock);
  final String id;
  final double yaw, tilt;
  final Animation<double> clock;
  @override
  void paint(Canvas canvas, Size size) {
    chamber(canvas, size);
    final t = clock.value;
    final a = yaw + t * .7, b = tilt;
    final scale = size.shortestSide * .39;
    canvas.translate(size.width / 2, size.height / 2);
    final beads = <(double, Offset, double, Color)>[];
    void add(double x, double y, double z, double r, Color color) {
      final u = x * sin(a) + y * cos(a);
      final d = u * cos(b) + z * sin(b);
      beads.add((
        d,
        Offset(x * cos(a) - y * sin(a), u * sin(b) - z * cos(b)) * scale,
        r * scale * (1 + d * .09),
        color,
      ));
    }

    const blue = Color(0xff4c8dff), white = Color(0xffdde1e6);
    if (id == 'decay') {
      final n = (64 * pow(.5, t * 3)).round();
      for (int i = 0; i < 64; i++) {
        add(
          ((i % 4) - 1.5) * .38,
          ((i ~/ 4 % 4) - 1.5) * .38,
          ((i ~/ 16) - 1.5) * .38,
          .09,
          (i * 37 % 64) < n ? blue : const Color(0xff333a45),
        );
      }
    } else if (id == 'light') {
      for (final r in [.42, .83]) {
        canvas.drawCircle(
          Offset.zero,
          scale * r,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = const Color(0x77e8edf5),
        );
      }
      add(0, 0, 0, .115, blue);
      final f = ((t - .35) / .25).clamp(0.0, 1.0);
      add(.83 - .41 * f, 0, 0, .07, white);
      if (t > .6) {
        add(
          .42 + 1.55 * (t - .6),
          0,
          .15 * sin(40 * t),
          .055,
          const Color(0xffff6b6b),
        );
      }
    } else {
      final oxygen = id == 'atom';
      final count = oxygen ? 16 : 14;
      for (int i = 0; i < count; i++) {
        final z = 1 - 2 * (i + .5) / count;
        final r = sqrt(1 - z * z);
        final distance = id == 'isotopes' && i >= 12
            ? 0.36 + .65 * (1 - t)
            : .36;
        final proton =
            i < (oxygen ? 8 : 6) || (id == 'beta' && i == 6 && t >= .45);
        add(
          r * cos(i * 2.4) * distance,
          r * sin(i * 2.4) * distance,
          z * distance,
          .155,
          proton
              ? blue
              : id == 'isotopes' && i >= 12
              ? const Color(0xffff8a8a)
              : white,
        );
      }
      if (oxygen) {
        final random = Random(7);
        for (int i = 0; i < 420; i++) {
          final z = 2 * random.nextDouble() - 1,
              phi = 2 * pi * random.nextDouble(),
              r = .56 + .48 * random.nextDouble();
          add(
            r * sqrt(1 - z * z) * cos(phi),
            r * sqrt(1 - z * z) * sin(phi),
            r * z,
            .009,
            white,
          );
        }
      }
      if (id == 'beta' && t >= .45) {
        final d = (t - .45) * 1.82;
        add(.30 + d, .19, .12, .06, const Color(0xffff8a8a));
        add(.30 - d, .19, -d, .05, const Color(0xffc596ff));
      }
    }
    beads.sort((a, b) => a.$1.compareTo(b.$1));
    for (final item in beads) {
      if (item.$3 < 1.5) {
        canvas.drawCircle(
          item.$2,
          item.$3,
          Paint()..color = item.$4.withValues(alpha: .45),
        );
      } else {
        bead(canvas, item.$2, item.$3, item.$4);
      }
    }
  }

  @override
  bool shouldRepaint(Nucleus old) => true;
}
