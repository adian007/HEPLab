import 'illustration.dart';
import 'field.dart';
import 'course_map.dart';
import 'lectures.dart';

import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'storage.dart';

typedef Lesson = ({
  String id,
  String unit,
  String title,
  String note,
  String question,
  List<String> answers,
  int correct,
  String why,
  int lab,
});
const lessons = <Lesson>[
  (
    id: 'atom',
    unit: '01   Atomic structure',
    title: 'Counting charges',
    note: 'The proton carries +e, the electron −e and the neutron zero. A neutral atom has one electron for each proton.',
    question:
        'Silicon has 14 protons. It loses one electron. What is its charge?',
    answers: ['−e', '+e', 'Zero'],
    correct: 1,
    why: 'Fourteen positive charges and thirteen negative charges leave one positive charge.',
    lab: 0,
  ),
  (
    id: 'isotopes',
    unit: '01   Atomic structure',
    title: 'Reading isotopes',
    note: 'Atomic number Z counts protons. Mass number A counts protons and neutrons. Isotopes share Z but have different neutron counts.',
    question: 'How many neutrons are in silicon-30 with Z = 14?',
    answers: ['16', '14', '30'],
    correct: 0,
    why: 'Subtract the 14 protons from the 30 nucleons.',
    lab: 0,
  ),
  (
    id: 'light',
    unit: '01   Atomic structure',
    title: 'An atom emits light',
    note: 'An electron in a bound state can move to a lower energy level by emitting a photon. Ignore recoil for this example.',
    question: 'A level drops from −3.4 to −13.6 eV. What energy does the photon carry?',
    answers: ['17 eV', '3.4 eV', '10.2 eV'],
    correct: 2,
    why: 'Photon energy equals the difference between the levels. The negative sign marks a bound state.',
    lab: 0,
  ),
  (
    id: 'decay',
    unit: '02   Nuclear physics',
    title: 'Half-life',
    note: 'Each unstable nucleus decays at a random time. After one half-life the expected surviving population halves.',
    question: 'Start with 800 nuclei. How many remain on average after three half-lives?',
    answers: ['400', '100', '200'],
    correct: 1,
    why: 'The expected count goes from 800 to 400, then 200 and finally 100.',
    lab: 0,
  ),
  (
    id: 'beta',
    unit: '02   Nuclear physics',
    title: 'Beta decay',
    note: 'In beta-minus decay a neutron becomes a proton, an electron and an electron antineutrino. The nucleon count stays fixed.',
    question: 'Carbon-14 has six protons. What is its daughter nucleus?',
    answers: ['Carbon-13', 'Boron-14', 'Nitrogen-14'],
    correct: 2,
    why: 'One neutron becomes a seventh proton. Seven protons identify nitrogen.',
    lab: 0,
  ),
  (
    id: 'attenuation',
    unit: '02   Nuclear physics',
    title: 'Inside an absorber',
    note: 'A proton beam crossing thickness x has survival probability exp(−x/λ) for a constant nuclear interaction length λ. Try the proton beam at 47 cm.',
    question: 'At one interaction length, roughly what fraction interacts?',
    answers: ['63%', '37%', '100%'],
    correct: 0,
    why: 'About 37% survive, leaving about 63% with a first interaction. Individual trials vary.',
    lab: 2,
  ),
  (
    id: 'field',
    unit: '03   Using HEPLab',
    title: 'Read a track',
    note: 'Select Vacuum in Tracker. Choose XY to look along the field axis. Change the sign of the charge at fixed transverse momentum and field.',
    question: 'What changes when only the charge sign reverses?',
    answers: [
      'Radius doubles',
      'Bending direction reverses',
      'Flight time halves',
    ],
    correct: 1,
    why: 'The magnetic force reverses. The radius depends on charge magnitude.',
    lab: 1,
  ),
  (
    id: 'signal',
    unit: '03   Using HEPLab',
    title: 'What counts as a hit?',
    note: 'In Tracker select Silicon and open Threshold scan under Silicon readout. The scan applies different thresholds to the same four channels.',
    question: 'What can increasing the threshold do?',
    answers: [
      'Suppress weak signals',
      'Increase energy loss',
      'Bend the track',
    ],
    correct: 0,
    why: 'Readout follows transport. A rejected signal can still correspond to a physical crossing.',
    lab: 4,
  ),
  (
    id: 'shower',
    unit: '03   Using HEPLab',
    title: 'Follow a photon',
    note: 'Open Showers and select Photon. Increase the silicon depth. In this simplified cascade photons convert into pairs, while charged leptons radiate photons.',
    question: 'Which particles appear at a photon conversion in this model?',
    answers: ['Two protons', 'Two photons', 'An electron and a positron'],
    correct: 2,
    why: 'The pair has zero net charge. A nearby nucleus can absorb recoil in a real conversion.',
    lab: 3,
  ),
  (
    id: 'replay',
    unit: '03   Using HEPLab',
    title: 'Reproduce an event',
    note: 'Enable loss fluctuations and save a tracker run. Start a new trial, then reopen the original from History. The seed controls reproducible random draws.',
    question: 'Which change samples a different set of fluctuations?',
    answers: ['Rotating the view', 'Changing the trial seed', 'Zooming in'],
    correct: 1,
    why: 'Camera movement changes only the display. The saved configuration and seed let Rust recompute a trial.',
    lab: 4,
  ),
  (
    id: "momentum",
    unit: "04   Relativistic motion",
    title: "Momentum and speed",
    note: "At low speed, doubling momentum almost doubles speed. Near light speed, extra momentum mostly raises the Lorentz factor. Use total energy including rest energy.",
    question: "Can a massive particle reach light speed at finite energy?",
    answers: ["Yes", "No", "Only in vacuum"],
    correct: 1,
    why: "The required energy grows without bound as speed approaches c.",
    lab: 1,
  ),
  (
    id: "time",
    unit: "04   Relativistic motion",
    title: "Moving clocks",
    note: "Proper time is measured along the moving particle’s path. In a lab where a particle moves at constant speed, its average lifetime is stretched by the Lorentz factor γ. Individual decay times still vary.",
    question: "For γ = 3, what happens to the mean lab lifetime?",
    answers: ["It triples", "It halves", "It stays fixed"],
    correct: 0,
    why: "The moving clock accumulates one unit of proper time for three lab units.",
    lab: 1,
  ),
  (
    id: "helix",
    unit: "04   Relativistic motion",
    title: "Pitch of a helix",
    note: "A uniform field along z bends the transverse momentum but leaves the parallel component unchanged in vacuum. Combining circular motion with steady axial motion produces a helix.",
    question: "Which component controls the radius in a fixed axial field?",
    answers: ["Total energy", "Longitudinal momentum", "Transverse momentum"],
    correct: 2,
    why: "Only motion across the field causes magnetic bending.",
    lab: 1,
  ),
  (
    id: "loss",
    unit: "05   Detector physics",
    title: "Energy in silicon",
    note: "A charged particle transfers energy to electrons in silicon. Part of the deposited energy produces mobile electron–hole pairs. An electric field in a real sensor separates those charges and generates a signal.",
    question: "Which process creates charge carriers?",
    answers: ["Ionization", "Magnetic bending", "Time dilation"],
    correct: 0,
    why: "Ionization frees electrons and leaves holes in the solid.",
    lab: 4,
  ),
  (
    id: "scatter",
    unit: "05   Detector physics",
    title: "Many small deflections",
    note: "A charged particle receives many small deflections from electric fields in matter. Their vector sum can point either way. The RMS angle describes a distribution across trials.",
    question: "At equal speed and thickness, which beam scatters more?",
    answers: ["Higher momentum", "Lower momentum", "Both equally"],
    correct: 1,
    why: "The typical deflection varies inversely with momentum.",
    lab: 4,
  ),
  (
    id: "depth",
    unit: "05   Detector physics",
    title: "Containing a shower",
    note: "A radiation length X₀ sets a characteristic scale for high-energy electromagnetic interactions. In our binary model each full step splits an energetic branch. Particles reaching the back face carry energy away.",
    question: "What does leakage mean?",
    answers: [
      "Electronic noise",
      "Energy leaving the absorber",
      "Energy converted into charge",
    ],
    correct: 1,
    why: "Escaping branches carry energy beyond the modeled volume.",
    lab: 3,
  ),
];

class Learn extends StatefulWidget {
  const Learn(this.store, this.engine, this.open, {super.key});
  final Experiments store;
  final FieldEngine engine;
  final ValueChanged<int> open;
  @override
  State<Learn> createState() => _LearnState();
}

class _LearnState extends State<Learn> {
  final days = <int>{};
  final done = <String>{};
  int? active, answer;
  int stage = 0;
  bool earned = false;
  bool ready = false, failed = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      done.addAll(await widget.store.completed());
      days.addAll(await widget.store.studyDays());
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> choose(Lesson l, int i, int correct) async {
    setState(() => answer = i);
    if (i == correct && stage == 3) {
      setState(() {
        earned = done.add(l.id);
        days.add(dayNumber(DateTime.now()));
      });
      try {
        await widget.store.complete(l.id);
      } catch (_) {
        if (mounted) setState(() => failed = true);
      }
    }
  }

  void enter(int? i) => setState(() {
    active = i;
    stage = 0;
    earned = false;
    answer = null;
  });
  void advance(int step) => setState(() {
    stage = step;
    answer = null;
  });
  @override
  Widget build(BuildContext context) {
    if (!ready) return const Center(child: CircularProgressIndicator());
    final a = active;
    final l = a == null ? null : lessons[a];
    final theme = Theme.of(context);
    final lecture = lectures[l?.id];
    final first = lessons.indexWhere((item) => !done.contains(item.id));
    final question = l == null
        ? null
        : switch (stage) {
            1 => (l.question, l.answers, l.correct, l.why),
            2 => (
              lecture!.prompt,
              lecture.choices,
              lecture.key,
              lecture.explanation,
            ),
            _ => applications[l.id]!,
          };
    final correct = question?.$3;
    final options = question?.$2;
    final count = lessons.where((e) => done.contains(e.id)).length;
    final run = streak(days, dayNumber(DateTime.now()));
    final awards = <String, bool>{
      'First steps': count > 0,
      for (final unit in lessons.map((e) => e.unit).toSet())
        unit.substring(5): lessons
            .where((e) => e.unit == unit)
            .every((e) => done.contains(e.id)),
      'Three days in a row':
          run >= 3 ||
          days.any((d) => days.contains(d - 1) && days.contains(d - 2)),
      'Course complete': count == lessons.length,
    };
    return ListView(
      key: a == null
          ? const PageStorageKey("course-map")
          : ValueKey((a, stage)),
      padding: const EdgeInsets.all(20),
      children: [
        if (failed)
          const Text('Local storage unavailable. Progress is temporary.'),
        if (l == null) ...[
          Text('Physics path', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Sheet([
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 8,
              children: [
                Text(
                  'Level ${1 + count ~/ 4}',
                  style: theme.textTheme.titleLarge,
                ),
                Text('${count * 10} XP', style: theme.textTheme.titleLarge),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      color: theme.colorScheme.primary,
                    ),
                    Text('$run day${run == 1 ? "" : "s"}'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: count == lessons.length ? 1 : count % 4 / 4,
              minHeight: 6,
            ),
            const SizedBox(height: 10),
            Text(
              count == lessons.length
                  ? 'All lessons complete'
                  : '${40 - (count % 4) * 10} XP to next level   ·   $count / ${lessons.length} lessons',
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                'Achievements   ${awards.values.where((v) => v).length} / ${awards.length}',
              ),
              children: [
                for (final entry in awards.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      entry.value ? Icons.emoji_events : Icons.lock_outline,
                      color: entry.value ? theme.colorScheme.primary : null,
                    ),
                    title: Text(entry.key),
                  ),
                const Text(
                  'Finish or review a lesson each day to extend your streak. Earn 10 XP once per lesson. Complete a chapter to earn its trophy.',
                ),
              ],
            ),
          ]),
          FilledButton(
            onPressed: () => enter(
              count == lessons.length
                  ? 0
                  : lessons.indexWhere((e) => !done.contains(e.id)),
            ),
            child: Text(
              count == 0
                  ? 'Start first lesson'
                  : count == lessons.length
                  ? 'Review course'
                  : 'Continue course',
            ),
          ),
          for (final unit in lessons.map((e) => e.unit).toSet()) ...[
            const SizedBox(height: 8),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: theme.colorScheme.surface,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      unit,
                      style: theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${lessons.where((e) => e.unit == unit && done.contains(e.id)).length} / ${lessons.where((e) => e.unit == unit).length}',
                  ),
                ],
              ),
            ),
            CourseTrail([
              for (final (i, item) in lessons.indexed)
                if (item.unit == unit)
                  (
                    index: i,
                    name: item.title,
                    complete: done.contains(item.id),
                    current: i == first,
                  ),
            ], enter),
          ],
          const SizedBox(height: 16),
          Icon(
            Icons.emoji_events_outlined,
            size: 44,
            color: theme.colorScheme.primary,
          ),
          Center(
            child: Text(
              count == lessons.length
                  ? 'Course complete'
                  : 'Finish all ${lessons.length} lessons',
              style: theme.textTheme.titleMedium,
            ),
          ),
        ] else ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => enter(null),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Course map'),
            ),
          ),
          Text(l.unit, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Text(l.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 18),
          if (stage == 0) ...[
            Sheet(heading: 'Lecture', [
              Text(l.note, style: theme.textTheme.bodyLarge),
              const Divider(),
              Text(
                lecture!.formula,
                style: theme.textTheme.titleMedium!.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ]),
            Sheet(heading: 'Explore in 3D', [
              Illustration(l.id, widget.engine, key: ValueKey(l.id)),
            ]),
            Sheet(heading: 'Worked example', [
              Text(lecture.example, style: theme.textTheme.bodyLarge),
              if (l.lab != 0)
                TextButton.icon(
                  onPressed: () => widget.open(l.lab),
                  icon: const Icon(Icons.science_outlined),
                  label: const Text('Try in the lab'),
                ),
            ]),
            FilledButton(
              onPressed: () => advance(1),
              child: const Text('Start quiz · 3 questions'),
            ),
          ] else if (stage <= 3) ...[
            Text('Question $stage of 3', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (stage - 1 + (answer == correct ? 1 : 0)) / 3,
            ),
            const SizedBox(height: 18),
            Sheet([
              Text(question!.$1, style: theme.textTheme.titleMedium),
              const SizedBox(height: 14),
              for (final (i, option) in options!.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      backgroundColor: i == answer
                          ? i == correct
                                ? theme.colorScheme.primaryContainer
                                : theme.colorScheme.errorContainer
                          : null,
                    ),
                    onPressed: answer == correct
                        ? null
                        : () => choose(l, i, correct!),
                    child: Row(
                      children: [
                        Icon(
                          i != answer
                              ? Icons.radio_button_unchecked
                              : i == correct
                              ? Icons.check_circle
                              : Icons.cancel_outlined,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(option)),
                      ],
                    ),
                  ),
                ),
              if (answer != null) ...[
                const Divider(),
                Text(
                  answer == correct ? 'Correct' : 'Try again',
                  style: theme.textTheme.titleMedium,
                ),
                Text(question.$4),
              ],
            ]),
            if (answer == correct)
              FilledButton(
                onPressed: () => advance(stage + 1),
                child: Text(stage < 3 ? 'Next question' : 'Finish lesson'),
              ),
            TextButton(
              onPressed: () => advance(0),
              child: const Text('Read lecture again'),
            ),
          ] else ...[
            Sheet([
              Icon(
                Icons.emoji_events_outlined,
                size: 60,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                earned ? 'Lesson complete · +10 XP' : 'Review complete',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                '3 of 3 questions correct   ·   Level ${1 + count ~/ 4}\n$run-day streak',
                textAlign: TextAlign.center,
              ),
            ]),
            if (first >= 0)
              FilledButton(
                onPressed: () => enter(first),
                child: const Text('Next lesson'),
              ),
            OutlinedButton(
              onPressed: () => enter(null),
              child: const Text('Back to map'),
            ),
          ],
        ],
      ],
    );
  }
}
