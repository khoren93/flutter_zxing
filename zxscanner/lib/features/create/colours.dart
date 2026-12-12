import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/settings.dart';
import '../../ui/color_picker.dart';
import 'code_design.dart';

/// Colours of the modules: dark enough to read on white.
const List<Color> codeColours = <Color>[
  Color(0xFF0E1218),
  Color(0xFF334155),
  Color(0xFF1F3A5F),
  Color(0xFF1E3A8A),
  Color(0xFF2457D6),
  Color(0xFF0E7490),
  Color(0xFF00735D),
  Color(0xFF3F6212),
  Color(0xFF6D28D9),
  Color(0xFF86198F),
  Color(0xFFBE185D),
  Color(0xFFB91C1C),
  Color(0xFF9A3412),
  Color(0xFF92400E),
  Color(0xFF57534E),
  Color(0xFF000000),
];

/// Gradients of the modules.
const List<(Color, Color)> codeGradients = <(Color, Color)>[
  (Color(0xFF00A37A), Color(0xFF2563EB)),
  (Color(0xFF7C3AED), Color(0xFFDB2777)),
  (Color(0xFFC2410C), Color(0xFFB91C1C)),
  (Color(0xFF0E1218), Color(0xFF1F3A5F)),
  (Color(0xFF0E7490), Color(0xFF6D28D9)),
  (Color(0xFF1E3A8A), Color(0xFF0E7490)),
];

/// Grounds of a code and colours of its card: light papers, then dark
/// ones for light modules.
const List<Color> groundColours = <Color>[
  Color(0xFFFFFFFF),
  Color(0xFFF8FAFC),
  Color(0xFFF6F1E7),
  Color(0xFFFEF3C7),
  Color(0xFFFDE2E4),
  Color(0xFFEDE9FE),
  Color(0xFFE8EFFF),
  Color(0xFFE6FBF4),
  Color(0xFFECFCCB),
  Color(0xFFE5E7EB),
  Color(0xFF0E1218),
  Color(0xFF1F3A5F),
  Color(0xFF14532D),
  Color(0xFF3B0764),
  Color(0xFF7F1D1D),
];

/// Plates of a built-in logo: the code's colours and the services' own
/// kind of blue, green, violet and red.
const List<Color> logoColours = <Color>[
  Color(0xFF0E1218),
  Color(0xFF1F3A5F),
  Color(0xFF1877F2),
  Color(0xFF229ED9),
  Color(0xFF0E7490),
  Color(0xFF00735D),
  Color(0xFF1FA855),
  Color(0xFF6D28D9),
  Color(0xFF7360F2),
  Color(0xFFC13584),
  Color(0xFFDC2626),
  Color(0xFFEA580C),
  Color(0xFFF59E0B),
  Color(0xFF64748B),
  Color(0xFFFFFFFF),
];

/// The colour picker's words in the app's language.
ZxColorTexts colourTexts(AppLocalizations l) => ZxColorTexts(
  custom: l.colourCustom,
  title: l.colourTitle,
  hue: l.colourHue,
  saturation: l.colourSaturation,
  brightness: l.colourBrightness,
  hex: l.colourHex,
  hexProblem: l.colourHexProblem,
  recent: l.colourRecent,
  before: l.colourBefore,
  after: l.colourAfter,
  cancel: l.createCancel,
  done: l.createDone,
  colour: l.createColourLabel,
);

/// The colours picked lately in the colour picker, the latest first; at
/// most [recentColoursMax]. Kept between launches.
final NotifierProvider<RecentColoursNotifier, List<Color>>
recentColoursProvider = NotifierProvider<RecentColoursNotifier, List<Color>>(
  RecentColoursNotifier.new,
);

/// How many recent colours are kept.
const int recentColoursMax = 8;

/// Holds the recent colours.
class RecentColoursNotifier extends StoredNotifier<List<Color>> {
  RecentColoursNotifier() : super('recentColours', const <Color>[]);

  @override
  List<Color> decode(Object json) => <Color>[
    for (final Object? c in json as List<Object?>)
      if (colorOf(c) case final Color colour) colour,
  ];

  @override
  Object encode(List<Color> value) => <String>[
    for (final Color c in value) colorHex(c),
  ];

  /// Puts [colour] first.
  void add(Color colour) => save(
    <Color>[
      colour,
      ...state.where((Color c) => c.toARGB32() != colour.toARGB32()),
    ].take(recentColoursMax).toList(),
  );
}

/// [ZxColorPicker] with the app's words and recent colours.
class CreateColourPicker extends ConsumerWidget {
  const CreateColourPicker({
    required this.value,
    required this.onChanged,
    required this.label,
    required this.palette,
    this.extras = const <ZxColorExtra>[],
    super.key,
  });

  final Color value;
  final ValueChanged<Color> onChanged;
  final String label;
  final List<Color> palette;
  final List<ZxColorExtra> extras;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZxColorPicker(
    value: value,
    onChanged: onChanged,
    label: label,
    texts: colourTexts(context.l10n),
    palette: palette,
    extras: extras,
    recent: ref.watch(recentColoursProvider),
    onRecent: ref.read(recentColoursProvider.notifier).add,
  );
}

/// [ZxColorButton] with the app's words and recent colours.
class CreateColourButton extends ConsumerWidget {
  const CreateColourButton({
    required this.value,
    required this.onChanged,
    required this.label,
    super.key,
  });

  final Color value;
  final ValueChanged<Color> onChanged;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZxColorButton(
    value: value,
    onChanged: onChanged,
    label: label,
    texts: colourTexts(context.l10n),
    recent: ref.watch(recentColoursProvider),
    onRecent: ref.read(recentColoursProvider.notifier).add,
  );
}
