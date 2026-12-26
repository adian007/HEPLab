import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'field.dart';
import 'layout.dart';
import 'learn.dart';
import 'absorber.dart';
import 'tracker.dart';
import 'storage.dart';

void main() {
  Widget home;
  try {
    home = FieldPage(engine: FieldEngine.device());
  } catch (_) {
    home = const Scaffold(
      body: Center(child: Text('The native physics engine is missing.')),
    );
  }
  runApp(
    MaterialApp(
      title: 'HEPLab',
      debugShowCheckedModeBanner: false,
      theme: labTheme(Brightness.light),
      darkTheme: labTheme(Brightness.dark),
      home: home,
    ),
  );
}

class FieldPage extends StatefulWidget {
  const FieldPage({super.key, required this.engine});
  final FieldEngine engine;
  @override
  State<FieldPage> createState() => _FieldState();
}

class _FieldState extends State<FieldPage> {
  int tab = 0, beam = 0, lessonLaunch = 0;
  bool learning = false;
  final store = Experiments();
  static const defaults = {
    'fluctuate': true,
    'um': 300,
    'threshold': 40,
    'seed': 42,
    'scatter': true,
  };
  late Json result = widget.engine.track(1, 2, -1, 4, .5, 13, sensor: defaults);
  Json? previous;

  void update({
    double? pt,
    double? bz,
    int? charge,
    double? path,
    double? eta,
    int? species,
    Json? sensor,
    bool vacuum = false,
  }) {
    final c = result['config'];
    try {
      final next = widget.engine.track(
        pt ?? c['pt_gev_c'],
        bz ?? c['bz_t'],
        charge ?? c['charge_e'],
        path ?? c['path_m'],
        eta ?? c['eta'] ?? 0.0,
        species ?? c['abs_pdg'] ?? 13,
        sensor: vacuum || species == 11 ? null : sensor ?? c['sensor'],
      );
      setState(() => result = next);
      if (species == 11 && c['sensor'] != null) {
        message('Electrons use vacuum mode. Radiative loss is not modeled.');
      }
    } on ArgumentError catch (e) {
      message(e.message?.toString() ?? 'Outside the model range.');
    }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> history() async {
    try {
      final rows = await store.list();
      if (!mounted) return;
      if (rows.isEmpty) {
        message('Save an experiment to replay it.');
        return;
      }
      final selected = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => SafeArea(
          child: ListView(
            children: [
              const ListTile(title: Text('Replay a saved experiment')),
              for (final row in rows)
                ListTile(
                  title: Text('Run #${row["id"]}'),
                  subtitle: Text(row['created'] as String),
                  onTap: () => Navigator.pop(context, row['payload']),
                ),
            ],
          ),
        ),
      );
      if (selected != null && mounted) replay(selected);
    } catch (_) {
      message('Could not open the local experiment history.');
    }
  }

  void replay(String payload) {
    try {
      final next = widget.engine.replay(payload);
      setState(() {
        previous = result;
        result = next;
      });
    } catch (_) {
      message('Choose a compatible field laboratory v1 experiment.');
    }
  }

  Widget control(
    String name,
    double value,
    String unit,
    double min,
    double max,
    ValueChanged<double> onChange,
  ) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(name)),
          Text('${value.toStringAsFixed(1)} $unit'),
        ],
      ),
      Semantics(
        label: name,
        child: Slider(
          key: ValueKey(name),
          value: value,
          min: min,
          max: max,
          divisions: ((max - min) * 10).round(),
          onChanged: (v) => onChange((v * 10).round() / 10),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = result['config'];
    final radius = result['radius_m'];
    final Json? sensor = c['sensor'];
    void preset(int um, int threshold, bool scatter) => update(
      pt: .5,
      bz: 1,
      charge: -1,
      path: 4,
      eta: .2,
      species: 13,
      sensor: {
        ...defaults,
        'um': um,
        'threshold': threshold,
        'scatter': scatter,
      },
    );
    final species = c['abs_pdg'] ?? 13;
    const names = {
      11: ['Electron', 'Positron'],
      13: ['Muon', 'Antimuon'],
      211: ['Pion −', 'Pion +'],
      2212: ['Antiproton', 'Proton'],
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('HEPLab'),
        actions: tab == 0
            ? [
                IconButton(
                  tooltip: 'Save locally',
                  icon: const Icon(Icons.save_outlined),
                  onPressed: () async {
                    try {
                      await store.save(package(result));
                      message('Saved on this device.');
                    } catch (_) {
                      message('Could not save this experiment.');
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Replay saved runs',
                  icon: const Icon(Icons.history),
                  onPressed: history,
                ),
                PopupMenuButton<String>(
                  onSelected: (action) async {
                    try {
                      if (action == 'copy') {
                        await Clipboard.setData(
                          ClipboardData(text: package(result)),
                        );
                        message('Experiment JSON copied.');
                      } else {
                        final data = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        if (mounted) replay(data?.text ?? '');
                      }
                    } catch (_) {
                      message('Clipboard unavailable.');
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'copy',
                      child: Text('Copy experiment JSON'),
                    ),
                    PopupMenuItem(
                      value: 'paste',
                      child: Text('Replay from clipboard'),
                    ),
                  ],
                ),
              ]
            : null,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() {
          tab = index;
          learning = learning || index == 2;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.track_changes),
            label: 'Tracker',
          ),
          NavigationDestination(
            icon: Icon(Icons.scatter_plot_outlined),
            label: 'Showers',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            label: 'Learn',
          ),
        ],
      ),
      body: IndexedStack(
        index: tab,
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Magnetic field laboratory',
                    style: Theme.of(context).textTheme.titleMedium!
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ...[
                    Wrap(
                      spacing: 6,
                      children: [
                        ChoiceChip(
                          showCheckmark: false,
                          label: const Text('Silicon'),
                          selected: sensor != null,
                          onSelected: (_) => update(
                            sensor: defaults,
                            species: species == 11 ? 13 : species,
                          ),
                        ),
                        ChoiceChip(
                          showCheckmark: false,
                          label: const Text('Vacuum'),
                          selected: sensor == null,
                          onSelected: (_) => update(vacuum: true),
                        ),
                        PopupMenuButton<int>(
                          tooltip: 'Experiments',
                          onSelected: (v) {
                            if (v == 0) {
                              preset(300, 40, false);
                            }
                            if (v == 1) {
                              preset(1000, 40, true);
                            }
                            if (v == 2) {
                              preset(300, 125, true);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 0,
                              child: Text('Ionization loss'),
                            ),
                            PopupMenuItem(
                              value: 1,
                              child: Text('Multiple scattering'),
                            ),
                            PopupMenuItem(
                              value: 2,
                              child: Text('Threshold scan'),
                            ),
                          ],
                          icon: const Icon(Icons.tune),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (sensor != null)
                      Text(
                        '${result["loss_kev"].toStringAsFixed(1)} keV lost   ·   ${result["accepted"]} / ${result["hits"].length} signals above threshold',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    Tracker(result, previous),
                    const SizedBox(height: 8),
                  ],
                  Sheet(heading: 'Track measurements', [
                    if (sensor != null) ...[
                      Reading(
                        'Mean loss',
                        '${(result["hits"] as List).fold<double>(0, (sum, h) => sum + h["mean_kev"]).toStringAsFixed(1)} keV',
                      ),
                      Reading(
                        'Trial loss',
                        '${result["loss_kev"].toStringAsFixed(1)} keV',
                      ),
                      const Divider(),
                    ],
                    if (result['energy_gev'] != null) ...[
                      Reading(
                        'Initial energy',
                        '${result["energy_gev"].toStringAsFixed(3)} GeV',
                      ),
                      Reading('Speed β', result['beta'].toStringAsFixed(5)),
                      Reading(
                        'Longitudinal p',
                        '${result["pz_gev_c"].toStringAsFixed(2)} GeV/c',
                      ),
                    ],
                    Reading(
                      'Initial radius',
                      radius == null
                          ? 'Zero field'
                          : '${radius.toStringAsFixed(4)} m',
                    ),
                    Reading(
                      'Flight time',
                      '${result["flight_ns"].toStringAsFixed(3)} ns',
                    ),
                    if (previous != null)
                      Text(
                        'Pinned flight time ${previous!["flight_ns"].toStringAsFixed(3)} ns · path ${previous!["config"]["path_m"]} m',
                        textAlign: TextAlign.center,
                      ),
                    if (previous != null)
                      TextButton(
                        onPressed: () => setState(() => previous = null),
                        child: const Text('Hide previous track (grey)'),
                      ),
                  ]),
                  Sheet(heading: 'Particle and field', [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry in {
                          11: 'e±',
                          13: 'μ±',
                          211: 'π±',
                          2212: 'p / p̄',
                        }.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: species == entry.key,
                            onSelected: (_) => update(species: entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: -1,
                          label: Text(names[species]![0]),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text(names[species]![1]),
                        ),
                      ],
                      selected: {c['charge_e'] as int},
                      onSelectionChanged: (v) => update(charge: v.first),
                    ),
                    const SizedBox(height: 14),
                    control(
                      'Transverse momentum',
                      c['pt_gev_c'],
                      'GeV/c',
                      .1,
                      20,
                      (v) => update(pt: v),
                    ),
                    control(
                      'Field Bz',
                      c['bz_t'],
                      'T',
                      -10,
                      10,
                      (v) => update(bz: v),
                    ),
                    control(
                      'Path',
                      c['path_m'],
                      'm',
                      .1,
                      10,
                      (v) => update(path: v),
                    ),
                    control(
                      'Pseudorapidity η',
                      c['eta'] ?? 0.0,
                      '',
                      -3,
                      3,
                      (v) => update(eta: v),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('Tight helix'),
                          onPressed: () =>
                              update(pt: .4, bz: 3.8, path: 6, eta: .3),
                        ),
                        ActionChip(
                          label: const Text('Forward track'),
                          onPressed: () =>
                              update(pt: 1, bz: 2, path: 4, eta: 2),
                        ),
                        ActionChip(
                          label: const Text('Zero field'),
                          onPressed: () => update(bz: 0),
                        ),
                        ActionChip(
                          label: const Text('Pin comparison'),
                          onPressed: () => setState(() => previous = result),
                        ),
                      ],
                    ),
                  ]),
                  if (sensor != null)
                    Sheet([
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Energy loss fluctuations'),
                        subtitle: const Text(
                          'Mean-centred Moyal approximation',
                        ),
                        value: sensor['fluctuate'] == true,
                        onChanged: (v) =>
                            update(sensor: {...sensor, 'fluctuate': v}),
                      ),
                      Text(
                        'Silicon readout',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Exit energy ${result["exit_energy_gev"].toStringAsFixed(6)} GeV · seed ${sensor["seed"]}',
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Multiple scattering'),
                        value: sensor['scatter'],
                        onChanged: (v) =>
                            update(sensor: {...sensor, 'scatter': v}),
                      ),
                      for (final field in ['um', 'threshold']) ...[
                        Text(
                          field == 'um'
                              ? 'Layer thickness   ${sensor[field]} µm'
                              : 'Threshold   ${sensor[field]} ADC',
                        ),
                        Slider(
                          value: sensor[field].toDouble(),
                          min: field == 'um' ? 100 : 0,
                          max: 1000,
                          divisions: field == 'um' ? 18 : 200,
                          onChanged: (v) =>
                              update(sensor: {...sensor, field: v.round()}),
                        ),
                      ],
                      ExpansionTile(
                        title: const Text('Threshold scan'),
                        subtitle: const Text(
                          'Recorded channels for the same trial',
                        ),
                        children: [
                          for (final row in result['scan'])
                            ListTile(
                              onTap: () => update(
                                sensor: {
                                  ...sensor,
                                  'threshold': row['threshold'],
                                },
                              ),
                              leading: SizedBox(
                                width: 80,
                                child: Text('${row["threshold"]} ADC'),
                              ),
                              title: LinearProgressIndicator(
                                value: row['accepted'] / 4,
                                minHeight: 8,
                              ),
                              trailing: Text('${row["accepted"]} / 4'),
                            ),
                        ],
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('New scattering and noise trial'),
                        onPressed: () => update(
                          sensor: {
                            ...sensor,
                            'seed': (sensor['seed'] + 1) % 4294967296,
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Pin a track, then vary thickness or repeat the trial. Change the threshold to suppress weak signals without changing the path. White marks recorded hits, grey marks rejected crossings.',
                      ),
                      const Divider(),
                      const Text(
                        'First pass only. Mean Bethe loss with optional Moyal fluctuations and Gaussian scattering. The 10-bit readout uses 4 ADC noise and 1 ADC/keV. Showers and proton interactions use a separate absorber.',
                      ),
                    ]),
                  Sheet(heading: 'Try it yourself', [
                    const Text(
                      'In vacuum, compare a proton and a positron with the same momentum. Which arrives first?',
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'At fixed momentum the heavier particle travels more slowly. In vacuum, equal charges follow the same path at fixed momentum. The transverse radius is pT / (0.299792458 |Bz|) in metres for unit charge, GeV/c and tesla. Set η to zero for a planar orbit. The barrel spans z = ±2 m. Vacuum mode omits material and electronics.',
                    ),
                  ]),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Absorber(widget.engine, beam, key: ValueKey(lessonLaunch)),
          ),
          if (learning)
            SafeArea(
              child: Learn(store, widget.engine, (target) {
                if (target == 1) {
                  update(vacuum: true);
                }
                if (target == 4) {
                  preset(300, 40, true);
                }
                setState(() {
                  tab = target == 1 || target == 4 ? 0 : 1;
                  if (tab == 1) {
                    lessonLaunch++;
                    beam = target == 2 ? 2 : 1;
                  }
                });
              }),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }
}
