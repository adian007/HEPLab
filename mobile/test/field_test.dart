import 'package:heplab_mobile/illustration.dart';
import 'package:heplab_mobile/layout.dart';
import 'package:heplab_mobile/learn.dart';
import 'package:heplab_mobile/lectures.dart';
import 'package:heplab_mobile/storage.dart';

import 'dart:ffi' show DynamicLibrary;

import 'package:flutter_test/flutter_test.dart';
import 'package:heplab_mobile/field.dart';
import 'package:heplab_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

class MemoryStore extends Experiments {
  final ids = <String>{};
  @override
  Future<Set<int>> studyDays() async => <int>{};
  @override
  Future<Set<String>> completed() async => ids;
  @override
  Future<void> complete(String id) async {
    ids.add(id);
  }
}

void main() {
  const path = String.fromEnvironment('HEPLAB_LIBRARY');
  final engine = FieldEngine(DynamicLibrary.open(path));
  test('native results round trip without trusting saved measurements', () {
    final result = engine.run(1, 2, -1, 4);
    expect(result['points_m'].length, 513);
    expect(result['radius_m'], closeTo(1.667820476, 1e-8));
    result['radius_m'] = 999;
    expect(
      engine.replay(package(result))['radius_m'],
      closeTo(1.667820476, 1e-8),
    );
    expect(engine.run(1, 0, 1, 4)['radius_m'], isNull);
    expect(() => engine.run(-1, 0, 1, 4), throwsArgumentError);
    expect(() => engine.replay('{}'), throwsA(anything));
  });
  test('charge reversal reflects the entire path and rejects ABI overflow', () {
    final a = engine.run(1, 2, 1, 4);
    final b = engine.run(1, 2, -1, 4);
    expect(a['flight_ns'], b['flight_ns']);
    for (var i = 0; i <= 512; i++) {
      final point = a['points_m'][i];
      expect(b['points_m'][i], [point[0], -point[1], point[2]]);
    }
    expect(() => engine.run(1, 2, 4294967297, 4), throwsArgumentError);
    expect(
      () => engine.replay(package(engine.run(1.03, 2, 1, 4))),
      throwsFormatException,
    );
  });
  test('tracker replay restores 3D kinematics and recomputes hits', () {
    final a = engine.track(1, 2, -1, 4, .5, 13);
    expect(a['points_m'].last[2], closeTo(1.84846863, 1e-7));
    a['hits'] = [];
    expect(engine.replay(package(a))['hits'].length, 4);
    expect(() => engine.track(1, 2, 1, 4, 0, 4294967307), throwsArgumentError);
  });
  test('seeded silicon replay recomputes digits and rejects ABI overflow', () {
    const sensor = {'um': 300, 'threshold': 40, 'seed': 42, 'scatter': true};
    final a = engine.track(1, 2, -1, 4, .5, 13, sensor: sensor);
    expect(a['accepted'], 4);
    expect(a['scan'].last['accepted'], 0);
    a['accepted'] = 999;
    expect(engine.replay(package(a))['accepted'], 4);
    expect(
      () => engine.track(
        1,
        2,
        -1,
        4,
        .5,
        13,
        sensor: {...sensor, 'seed': 4294967296},
      ),
      throwsFormatException,
    );
  });
  test('fluctuations and cascades replay', () {
    final r = engine.track(
      1,
      2,
      -1,
      4,
      .5,
      13,
      sensor: {
        'um': 300,
        'threshold': 40,
        'scatter': true,
        'fluctuate': true,
        'seed': 24,
      },
    );
    expect(engine.replay(package(r)), r);
    expect(engine.cascade(1, 4, 100, 123)['absorbed_gev'], 4);
    expect(engine.cascade(2, 10, 47, 42)['segments'].length, 100);
  });
  test('study days use calendar dates, not elapsed hours', () {
    final d = dayNumber(DateTime(2028, 3, 1));
    expect(streak({d - 2, d - 1, d}, d), 3);
    expect(streak({d - 2, d - 1}, d), 2);
    expect(streak({d - 2}, d), 0);
    expect(streak({d, d - 2}, d), 1);
  });
  test('every course stop has a lecture and three answer keys', () {
    expect(lessons.map((l) => l.id).toSet().length, lessons.length);
    for (final l in lessons) {
      final lecture = lectures[l.id]!;
      expect(lecture.example, isNotEmpty);
      expect(lecture.prompt, isNot(l.question));
      expect(l.answers[l.correct], isNotEmpty);
      expect(lecture.choices[lecture.key], isNotEmpty);
    }
  });
  testWidgets('narrow map restores previous progress', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final store = MemoryStore()..ids.add('atom');
    await t.pumpWidget(
      MaterialApp(
        theme: labTheme(Brightness.dark),
        home: Scaffold(body: Learn(store, engine, (_) {})),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('10 XP'), findsOneWidget);
    expect(find.text('REVIEW'), findsOneWidget);
    await t.tap(find.text('Continue course'));
    await t.pumpAndSettle();
    expect(find.text('Reading isotopes'), findsOneWidget);
    expect(find.text('Lecture'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('play and rotate every lecture scene', (t) async {
    for (final l in lessons) {
      final q = applications[l.id]!;
      expect(q.$2[q.$3], isNotEmpty);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Illustration(l.id, engine, key: ValueKey(l.id)),
            ),
          ),
        ),
      );
      await t.tap(find.byTooltip('Play'));
      await t.pump(const Duration(milliseconds: 300));
      await t.dragFrom(const Offset(160, 100), const Offset(80, 5));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: l.id);
    }
  });
  testWidgets('course retry, completion and progress', (t) async {
    final store = MemoryStore();
    await t.pumpWidget(
      MaterialApp(
        theme: labTheme(Brightness.light),
        home: Scaffold(body: Learn(store, engine, (_) {})),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Counting charges'));
    await t.pumpAndSettle();
    Future<void> press(String label) async {
      await t.scrollUntilVisible(find.text(label), 120);
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    expect(find.text('Lecture'), findsOneWidget);
    expect(find.text('Zero'), findsNothing);
    await press('Start quiz · 3 questions');
    await t.tap(find.text('Zero'));
    await t.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(store.ids, isEmpty);
    await t.tap(find.text('+e'));
    await t.pumpAndSettle();
    expect(store.ids, isEmpty);
    await press('Next question');
    await press('−e');
    expect(store.ids, isEmpty);
    await press('Next question');
    await press('Protons');
    expect(store.ids, {'atom'});
    await press('Finish lesson');
    expect(find.text('Lesson complete · +10 XP'), findsOneWidget);
    await press('Next lesson');
    expect(find.text('Reading isotopes'), findsOneWidget);
  });
  testWidgets('shower modes on narrow display', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        theme: labTheme(Brightness.dark),
        home: FieldPage(engine: engine),
      ),
    );
    await t.tap(find.text('Showers'));
    await t.pumpAndSettle();
    await t.tap(find.text('Photon'));
    await t.pumpAndSettle();
    expect(find.text('Pair conversions'), findsOneWidget);
    await t.tap(find.text('Proton'));
    await t.pumpAndSettle();
    expect(find.text('Interacted'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('sliders update the local Rust result', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 860));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: FieldPage(engine: engine)));
    expect(find.textContaining('1.6678 m'), findsOneWidget);
    await tester.tap(find.text('XY'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Field Bz'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('Field Bz')),
    );
    slider.onChanged!(0);
    await tester.pump();
    await tester.ensureVisible(find.text('Magnetic field laboratory'));
    await tester.pumpAndSettle();
    expect(find.text('Zero field'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
