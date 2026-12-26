import 'package:material_ui/material_ui.dart';

/// Colours shared with the desktop app and the HEPLab mark.
const negativeTrack = Color(0xff4c8dff);
const positiveTrack = Color(0xffff6b6b);
const sceneBackground = Color(0xff0e1013);

ThemeData labTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  Color pick(int night, int day) => Color(dark ? night : day);
  final primary = pick(0xff4c8dff, 0xff2563d9);
  final surface = pick(0xff101215, 0xffffffff);
  final raised = pick(0xff1b1f25, 0xffeef0f3);
  final text = pick(0xffe6e8eb, 0xff181b1f);
  final muted = pick(0xff959ca6, 0xff5b626c);
  final line = pick(0xff2b3037, 0xffd8dbe0);
  final palette = ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: pick(0xff0b0d10, 0xffffffff),
    primaryContainer: pick(0xff1d2c47, 0xffdfe8fb),
    onPrimaryContainer: text,
    secondary: primary,
    onSecondary: pick(0xff0b0d10, 0xffffffff),
    secondaryContainer: pick(0xff232a36, 0xffe3e9f5),
    onSecondaryContainer: text,
    error: pick(0xffff6b6b, 0xffc0343f),
    onError: Colors.white,
    surface: surface,
    onSurface: text,
    onSurfaceVariant: muted,
    surfaceContainerLowest: surface,
    surfaceContainerLow: raised,
    surfaceContainer: raised,
    surfaceContainerHigh: raised,
    surfaceContainerHighest: raised,
    outline: line,
    outlineVariant: line,
  );
  final base = ThemeData(colorScheme: palette);
  final corners = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(6),
  );
  return base.copyWith(
    scaffoldBackgroundColor: surface,
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 18,
      shape: Border(bottom: BorderSide(color: line)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      height: 64,
      indicatorShape: corners,
      indicatorColor: palette.secondaryContainer,
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: corners,
      side: BorderSide(color: line),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: corners),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: corners,
        side: BorderSide(color: line),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: corners,
        side: BorderSide(color: line),
      ),
    ),
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall!.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: base.textTheme.bodyMedium!.copyWith(height: 1.45),
    ),
    dividerTheme: DividerThemeData(color: line, space: 26),
  );
}

class Sheet extends StatelessWidget {
  const Sheet(this.children, {super.key, this.heading});
  final String? heading;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (heading != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  heading!,
                  style: theme.textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class Reading extends StatelessWidget {
  const Reading(this.label, this.value, {super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );
}
