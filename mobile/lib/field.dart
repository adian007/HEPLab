import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

typedef _Run = Uint32 Function(Double, Double, Int32, Double, Uint32);
typedef _Read = Pointer<Uint8> Function();
typedef Json = Map<String, dynamic>;

class FieldEngine {
  FieldEngine(this.library) {
    // Fail during startup while the application can show the engine error.
    for (final symbol in [
      'heplab_field_v1',
      'heplab_result_v1',
      'heplab_tracker_v1',
      'heplab_silicon_v2',
      'heplab_cascade_v1',
    ]) {
      if (!library.providesSymbol(symbol)) throw StateError('Missing $symbol');
    }
  }
  factory FieldEngine.device() => FieldEngine(
    Platform.isIOS
        ? DynamicLibrary.process()
        : DynamicLibrary.open('libheplab_portable.so'),
  );

  final DynamicLibrary library;
  late final _run = library
      .lookupFunction<_Run, int Function(double, double, int, double, int)>(
        'heplab_field_v1',
      );
  late final _read = library.lookupFunction<_Read, Pointer<Uint8> Function()>(
    'heplab_result_v1',
  );

  Json run(double pt, double bz, int charge, double path) {
    if (charge != 1 && charge != -1) throw ArgumentError.value(charge);
    final size = _run(pt, bz, charge, path, 512);
    final result = jsonDecode(utf8.decode(_read().asTypedList(size))) as Json;
    if (result.containsKey('error')) throw ArgumentError(result['error']);
    return result;
  }

  late final _track = library
      .lookupFunction<
        Uint32 Function(Double, Double, Int32, Double, Double, Int32),
        int Function(double, double, int, double, double, int)
      >('heplab_tracker_v1');
  late final _silicon = library
      .lookupFunction<
        Uint32 Function(
          Double,
          Double,
          Int32,
          Double,
          Double,
          Int32,
          Uint32,
          Uint32,
          Uint32,
          Uint32,
        ),
        int Function(
          double,
          double,
          int,
          double,
          double,
          int,
          int,
          int,
          int,
          int,
        )
      >('heplab_silicon_v2');
  late final _cascade = library
      .lookupFunction<
        Uint32 Function(Uint32, Uint32, Uint32, Uint32),
        int Function(int, int, int, int)
      >('heplab_cascade_v1');
  Json cascade(int mode, int energy, int depth, int seed) {
    if ([mode, energy, depth, seed].any((n) => n < 0 || n > 0xffffffff)) {
      throw ArgumentError();
    }
    final size = _cascade(mode, energy, depth, seed);
    final r = jsonDecode(utf8.decode(_read().asTypedList(size))) as Json;
    if (r.containsKey('error')) {
      throw ArgumentError(r['error']);
    }
    return r;
  }

  Json track(
    double pt,
    double bz,
    int charge,
    double path,
    double eta,
    int species, {
    Json? sensor,
  }) {
    if (![-1, 1].contains(charge) || ![11, 13, 211, 2212].contains(species)) {
      throw ArgumentError();
    }
    final int size;
    if (sensor == null) {
      size = _track(pt, bz, charge, path, eta, species);
    } else {
      final int um = sensor['um'],
          threshold = sensor['threshold'],
          seed = sensor['seed'];
      final bool scatter = sensor['scatter'];
      if (um < 100 ||
          um > 1000 ||
          threshold < 0 ||
          threshold > 1000 ||
          seed < 0 ||
          seed > 0xffffffff) {
        throw const FormatException();
      }
      size = _silicon(
        pt,
        bz,
        charge,
        path,
        eta,
        species,
        um,
        threshold,
        seed,
        (scatter ? 1 : 0) + (sensor["fluctuate"] == true ? 2 : 0),
      );
    }
    final r = jsonDecode(utf8.decode(_read().asTypedList(size))) as Json;
    if (r.containsKey('error')) throw ArgumentError(r['error']);
    return r;
  }

  Json replay(String source) {
    if (source.length > 512000) throw const FormatException();
    final pkg = jsonDecode(source) as Json;
    final c = pkg['config'] as Json;
    if (pkg['version'] != 1 ||
        c['version'] != 1 ||
        ![
          'uniform-muon-v1',
          'ideal-barrel-v1',
          'silicon-barrel-v1',
          'silicon-moyal-v1',
        ].contains(c['model']) ||
        c['intervals'] != 512 ||
        ![-1, 1].contains(c['charge_e'])) {
      throw const FormatException();
    }
    final pt = (c['pt_gev_c'] as num).toDouble();
    final bz = (c['bz_t'] as num).toDouble();
    final path = (c['path_m'] as num).toDouble();
    if (pt < .1 ||
        pt > 20 ||
        bz.abs() > 10 ||
        path > 10 ||
        path < .1 ||
        [pt, bz, path].any((v) => !v.isFinite || (v * 10).round() / 10 != v)) {
      throw const FormatException();
    }
    if ((c['model'] == 'silicon-moyal-v1') !=
        (c['sensor']?['fluctuate'] == true)) {
      throw const FormatException();
    }
    if (c['model'] != 'uniform-muon-v1') {
      final eta = (c['eta'] as num).toDouble();
      if (!eta.isFinite || eta.abs() > 3 || (eta * 10).round() / 10 != eta) {
        throw const FormatException();
      }
      return track(
        pt,
        bz,
        c['charge_e'],
        path,
        eta,
        c['abs_pdg'],
        sensor: c['model'] == 'ideal-barrel-v1' ? null : c['sensor'] as Json,
      );
    }
    return run(pt, bz, c['charge_e'] as int, path);
  }
}

String package(Json result) => jsonEncode({
  'version': 1,
  'title': 'Magnetic field laboratory',
  'config': result['config'],
  'result': result,
});
