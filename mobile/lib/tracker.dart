import 'layout.dart';
import 'optics.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'field.dart';

class Tracker extends StatefulWidget {
  const Tracker(this.run, this.previous, {super.key});
  final Json run;
  final Json? previous;
  @override
  State<Tracker> createState() => _TrackerState();
}

class _TrackerState extends State<Tracker> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
    value: 1,
  );
  double yaw = .68, tilt = .42, zoom = 1;
  bool barrel = true;
  String view = '3D';
  @override
  void didUpdateWidget(Tracker old) {
    super.didUpdateWidget(old);
    if (old.run != widget.run) {
      clock.value = 1;
    }
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.run;
    return Column(
      children: [
        Row(
          children: [
            for (final name in ['3D', 'XY', 'XZ'])
              TextButton(
                onPressed: () => setState(() {
                  view = name;
                  yaw = name == '3D' ? 0.68 : 0;
                  tilt = name == '3D'
                      ? 0.42
                      : name == 'XY'
                      ? -pi / 2
                      : 0;
                  zoom = 1;
                }),
                child: Text(
                  name,
                  style: TextStyle(
                    fontWeight: name == view
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            const Spacer(),
            IconButton(
              tooltip: 'Toggle layers',
              icon: Icon(barrel ? Icons.layers : Icons.layers_clear),
              onPressed: () => setState(() => barrel = !barrel),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: ColoredBox(
            color: sceneBackground,
            child: Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (d) => setState(() {
                    view = '3D';
                    yaw += d.delta.dx * .012;
                    tilt = (tilt + d.delta.dy * .012).clamp(-pi / 2, pi / 2);
                  }),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size(double.infinity, 330),
                      painter: Scene(
                        r,
                        widget.previous,
                        clock,
                        yaw,
                        tilt,
                        zoom,
                        barrel,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 14,
                  child: Text(
                    '$view   /   Drag to rotate',
                    style: const TextStyle(
                      color: Color(0xff959ca6),
                      fontSize: 12,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Row(
                    children: [
                      for (final sign in [-1, 1])
                        IconButton(
                          color: Colors.white,
                          tooltip: sign == 1 ? 'Zoom in' : 'Zoom out',
                          onPressed: () => setState(
                            () =>
                                zoom = (zoom * pow(1.4, sign)).clamp(.3, 10.0),
                          ),
                          icon: Icon(sign == 1 ? Icons.add : Icons.remove),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: clock,
          builder: (context, child) => Row(
            children: [
              IconButton(
                tooltip: clock.isAnimating ? 'Pause' : 'Play',
                icon: Icon(clock.isAnimating ? Icons.pause : Icons.play_arrow),
                onPressed: () => setState(() {
                  if (clock.isAnimating) {
                    clock.stop();
                  } else {
                    clock.forward(from: clock.value == 1 ? 0 : clock.value);
                  }
                }),
              ),
              Expanded(
                child: Slider(
                  value: clock.value,
                  onChanged: (v) => clock.value = v,
                  semanticFormatterCallback: (v) =>
                      '${(v * r["flight_ns"]).toStringAsFixed(2)} ns',
                ),
              ),
              Text('${(clock.value * r["flight_ns"]).toStringAsFixed(2)} ns'),
            ],
          ),
        ),
        if (r['hits'] != null)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('Barrel crossings   ${r["hits"].length} / 4'),
            subtitle: const Text('First pass · tap a layer to seek'),
            children: [
              for (final h in r['hits'])
                ListTile(
                  leading: const Icon(Icons.adjust),
                  title: Text(
                    'r = ${h["radius_m"]} m    z = ${h["position_m"][2].toStringAsFixed(3)} m',
                  ),
                  subtitle: h['digit'] == null
                      ? null
                      : Text(
                          '${h["deposit_kev"].toStringAsFixed(1)} keV · ${(h["theta0_rad"] * 1000).toStringAsFixed(2)} mrad RMS\n${h["digit"]["adc"] ?? "Below threshold"}${h["digit"]["accepted"] ? " ADC" : ""}${h["digit"]["saturated"] ? " (saturated)" : ""}',
                        ),
                  trailing: Text('${h["time_ns"].toStringAsFixed(3)} ns'),
                  onTap: () => clock.value = h['time_ns'] / r['flight_ns'],
                ),
            ],
          ),
      ],
    );
  }
}

class Scene extends CustomPainter {
  Scene(
    this.run,
    this.previous,
    this.clock,
    this.yaw,
    this.tilt,
    this.zoom,
    this.barrel,
  ) : super(repaint: clock);
  final Json run;
  final Json? previous;
  final Animation<double> clock;
  final double yaw, tilt, zoom;
  final bool barrel;
  @override
  void paint(Canvas canvas, Size size) {
    chamber(canvas, size);
    final cy = cos(yaw), sy = sin(yaw), ct = cos(tilt), st = sin(tilt);
    Offset project(double x, double y, double z) =>
        Offset(cy * x - sy * y, st * (sy * x + cy * y) - ct * z);
    Offset point(List p) => project(p[0], p[1], p[2]);
    // Orthographic camera, identical scale on all three world axes.
    double span = barrel ? max(1.0, 2 * ct.abs() + st.abs()) : .01;
    for (final data in [run, previous]) {
      if (data != null) {
        for (final p in data['points_m']) {
          span = max(span, point(p).distance);
        }
      }
    }
    final k = size.shortestSide * .45 * zoom / span;
    canvas.translate(size.width / 2, size.height / 2);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void line(Offset a, Offset b, Color c, double width) => canvas.drawLine(
      a * k,
      b * k,
      pen
        ..color = c
        ..strokeWidth = width,
    );
    void label(String text, Offset at, Color color) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, at);
      painter.dispose();
    }

    final charge = run['config']['charge_e'] as int;
    final trackColor = charge < 0 ? negativeTrack : positiveTrack;
    if (barrel) {
      drawBarrel(canvas, k, project, cy, sy, ct, st, trackColor);
    }
    final unit = span * .72 / zoom;
    for (final a in [
      ('x', project(unit, 0, 0)),
      ('y', project(0, unit, 0)),
      ('z', project(0, 0, unit)),
    ]) {
      if (a.$2.distance * k < 14) continue;
      line(Offset.zero, a.$2, const Color(0x66959ca6), 1);
      label(a.$1, a.$2 * k, Colors.white);
    }
    void track(Json data, double t, Color color) {
      final points = data['points_m'] as List;
      final index = (points.length - 1) * t;
      final path = Path();
      for (int i = 0; i <= index.floor(); i++) {
        final p = point(points[i]) * k;
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      final end =
          Offset.lerp(
            point(points[index.floor()]),
            point(points[index.ceil()]),
            index % 1,
          )! *
          k;
      path.lineTo(end.dx, end.dy);
      canvas.drawPath(
        path,
        pen
          ..strokeWidth = 3
          ..color = color,
      );
      bead(canvas, end, 4.5, color);
    }

    if (previous != null) track(previous!, 1, const Color(0xff6b727c));
    track(run, clock.value, trackColor);
    for (final h in run['hits'] ?? []) {
      if (h['time_ns'] <= clock.value * run['flight_ns'] + 1e-10) {
        bead(
          canvas,
          point(h['position_m']) * k,
          3.5,
          h['digit']?['accepted'] == false
              ? const Color(0xff6b727c)
              : const Color(0xfff5f7fa),
        );
      }
    }
    final start = Offset(15 - size.width / 2, size.height / 2 - 18);
    canvas.drawLine(
      start,
      start + const Offset(48, 0),
      pen
        ..color = Colors.white
        ..strokeWidth = 2,
    );
    label(
      '${(48 / k).toStringAsPrecision(3)} m',
      start - const Offset(0, 17),
      Colors.white,
    );
  }

  /// Cutaway barrel drawn back to front. Faces toward the camera are left out,
  /// and a tile lights up once the track has crossed it.
  void drawBarrel(
    Canvas canvas,
    double k,
    Offset Function(double, double, double) project,
    double cy,
    double sy,
    double ct,
    double st,
    Color hitColor,
  ) {
    const staves = 20, slices = 6;
    final length = run['half_length_m'] as double? ?? 2.0;
    final radii = (run['layers_m'] as List? ?? [.25, .5, .75, 1.0])
        .cast<num>()
        .map((r) => r.toDouble())
        .toList();
    int stave(num x, num y) =>
        ((atan2(y, x) + 2 * pi) % (2 * pi) / (2 * pi / staves)).floor() %
        staves;
    int slice(num z) =>
        ((z + length) / (2 * length / slices)).floor().clamp(0, slices - 1);
    final lit = <(int, int, int)>{};
    for (final h in run['hits'] ?? []) {
      if (h['time_ns'] > clock.value * run['flight_ns'] + 1e-10) continue;
      final p = h['position_m'];
      final radius = (h['radius_m'] as num).toDouble();
      final layer = radii.indexWhere((r) => (r - radius).abs() < 1e-6);
      if (layer >= 0) lit.add((layer, stave(p[0], p[1]), slice(p[2])));
    }

    final faces = <(double, Path, Color)>[];
    for (var layer = 0; layer < radii.length; layer++) {
      final r = radii[layer];
      for (var i = 0; i < staves; i++) {
        final a = i * 2 * pi / staves, b = (i + 1) * 2 * pi / staves;
        final middle = (a + b) / 2;
        // How strongly this face points toward the camera.
        final facing = ct * (sy * cos(middle) + cy * sin(middle));
        final side = cy * cos(middle) - sy * sin(middle);
        for (var j = 0; j < slices; j++) {
          final hit = lit.contains((layer, i, j));
          if (facing > .2 && !hit) continue;
          final z0 = -length + j * 2 * length / slices + .02;
          final z1 = z0 + 2 * length / slices - .04;
          Offset corner(double angle, double z) =>
              project(r * cos(angle), r * sin(angle), z) * k;
          final path = Path()
            ..addPolygon([
              corner(a + .012, z0),
              corner(b - .012, z0),
              corner(b - .012, z1),
              corner(a + .012, z1),
            ], true);
          final shade = (1 - side.abs()) * .75 + .25;
          final base = Color.lerp(
            const Color(0xff161a20),
            const Color(0xff55657c),
            shade * (.45 + .55 * layer / radii.length),
          )!;
          final z = (z0 + z1) / 2;
          final depth =
              r * (ct * (sy * cos(middle) + cy * sin(middle))) + st * z;
          faces.add((
            depth,
            path,
            hit ? hitColor.withValues(alpha: .9) : base.withValues(alpha: .5),
          ));
        }
      }
    }
    faces.sort((a, b) => a.$1.compareTo(b.$1));
    final fill = Paint();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .6
      ..color = const Color(0x26aeb8c8);
    for (final face in faces) {
      canvas.drawPath(face.$2, fill..color = face.$3);
      canvas.drawPath(face.$2, edge);
    }
  }

  @override
  bool shouldRepaint(Scene old) => true;
}
