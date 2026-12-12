import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/db/database.dart';
import '../../data/library.dart';
import '../../data/providers.dart';
import '../../platform/code_files.dart';
import '../../platform/code_maker.dart';
import '../../platform/file_limits.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'code_design.dart';
import 'code_image.dart';
import 'create_widgets.dart';
import 'error_correction_row.dart';
import 'logo_image.dart';

/// A style the user saved: its row and its design.
final class SavedStyle {
  const SavedStyle(this.row, this.design, {this.isDefault = false});

  /// Reads a `StylePresets` row: `{"style": {...}, "default": true}`.
  factory SavedStyle.of(StylePresetRow row) {
    bool isDefault = false;
    try {
      final Object? json = jsonDecode(row.style);
      if (json is Map<String, Object?>) {
        isDefault = json['default'] == true;
      }
    } on FormatException {
      // Drawn classic.
    }
    return SavedStyle(row, CodeDesign.decode(row.style), isDefault: isDefault);
  }

  final StylePresetRow row;
  final CodeDesign design;
  final bool isDefault;

  static String encode(CodeDesign design, {required bool isDefault}) =>
      jsonEncode(<String, Object?>{
        'style': design.toJson(),
        if (isDefault) 'default': true,
      });
}

/// The user's styles in their order.
final StreamProvider<List<SavedStyle>> savedStylesProvider =
    StreamProvider<List<SavedStyle>>(
      (Ref ref) => ref
          .watch(libraryProvider)
          .watchPresets()
          .map(
            (List<StylePresetRow> rows) => <SavedStyle>[
              for (final StylePresetRow r in rows) SavedStyle.of(r),
            ],
          ),
    );

/// Saves [design] as a style called [name]; a default style takes the
/// place of the one before.
Future<void> saveStyle(
  LibraryRepository library,
  List<SavedStyle> before, {
  required String name,
  required CodeDesign design,
  required bool isDefault,
}) async {
  if (isDefault) {
    for (final SavedStyle s in before.where((SavedStyle s) => s.isDefault)) {
      await library.editPreset(
        s.row.id,
        style: SavedStyle.encode(s.design, isDefault: false),
      );
    }
  }
  await library.addPreset(
    name,
    SavedStyle.encode(design, isDefault: isDefault),
  );
}

/// The four parts of a style.
enum StylePart { shape, colour, logo, frame }

/// Solid colours of the modules: dark enough on white.
const List<Color> codeColours = <Color>[
  Color(0xFF0E1218),
  Color(0xFF1F3A5F),
  Color(0xFF00735D),
  Color(0xFF6D28D9),
  Color(0xFFB91C1C),
  Color(0xFF9A3412),
];

/// Gradients of the modules.
const List<(Color, Color)> codeGradients = <(Color, Color)>[
  (Color(0xFF00A37A), Color(0xFF2563EB)),
  (Color(0xFF7C3AED), Color(0xFFDB2777)),
  (Color(0xFFC2410C), Color(0xFFB91C1C)),
  (Color(0xFF0E1218), Color(0xFF1F3A5F)),
];

/// Backgrounds: white, transparent, cream, mint, dark.
const List<Color> backgrounds = <Color>[
  Color(0xFFFFFFFF),
  Color(0x00000000),
  Color(0xFFF6F1E7),
  Color(0xFFE6FBF4),
  Color(0xFF0E1218),
];

/// Card colours of a frame.
const List<Color> cardColours = <Color>[
  Color(0xFFFFFFFF),
  Color(0xFF0E1218),
  Color(0xFFE6FBF4),
  Color(0xFFF6F1E7),
  Color(0xFFE8EFFF),
];

/// The text a preset's small code holds.
const CodeSpec _sample = CodeSpec(
  format: BarcodeFormat.qrCode,
  payload: 'ZXScanner',
);

/// The style controls (board ZxsCreateStyle): the saved styles first, then
/// shape, colour, logo and frame.
class StyleControls extends ConsumerStatefulWidget {
  const StyleControls({
    required this.design,
    required this.onChanged,
    this.caption,
    this.format = BarcodeFormat.qrCode,
    this.fixedErrorCorrection,
    super.key,
  });

  final CodeDesign design;
  final ValueChanged<CodeDesign> onChanged;

  /// The text the form suggests under the code ([suggestedCaption]): a
  /// card puts it there in place of its sample.
  final String? caption;

  /// The code's format: the error correction row offers its levels.
  final BarcodeFormat format;

  /// The error correction the code's standard fixes (EPC: M): the row
  /// shows it and cannot change it.
  final ErrorCorrection? fixedErrorCorrection;

  @override
  ConsumerState<StyleControls> createState() => _StyleControlsState();
}

class _StyleControlsState extends ConsumerState<StyleControls> {
  StylePart _part = StylePart.shape;

  CodeDesign get d => widget.design;

  void _set(CodeDesign design) => widget.onChanged(design);

  Future<void> _saveAs() async {
    final List<SavedStyle> before =
        ref.read(savedStylesProvider).value ?? const <SavedStyle>[];
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (BuildContext context) => SaveStyleSheet(
        design: d,
        onSave: (String name, CodeDesign design, bool isDefault) => saveStyle(
          ref.read(libraryProvider),
          before,
          name: name,
          design: design,
          isDefault: isDefault,
        ),
      ),
    );
    if ((saved ?? false) && mounted) {
      showCreateNotice(context, context.l10n.createStyleSaved);
    }
  }

  Future<void> _delete(SavedStyle style) async {
    final AppLocalizations l = context.l10n;
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => CreateConfirm(
        title: l.createDeleteStyleTitle(style.row.name),
        action: l.createDeleteStyle,
      ),
    );
    if (sure ?? false) {
      await ref.read(libraryProvider).deletePreset(style.row.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final List<SavedStyle> mine =
        ref.watch(savedStylesProvider).value ?? const <SavedStyle>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 96,
          child: ListView(
            key: const ValueKey<String>('create-presets'),
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (final SavedStyle s in mine)
                _PresetTile(
                  name: s.row.name,
                  design: s.design,
                  selected: _same(s.design, d),
                  onTap: () => _set(_apply(s.design)),
                ),
              for (final MapEntry<String, CodeDesign> e
                  in builtInDesigns.entries)
                _PresetTile(
                  name: e.key,
                  design: e.value,
                  selected: _same(e.value, d),
                  onTap: () => _set(_apply(e.value)),
                ),
              _PresetTile(
                name: l.createSaveStyleShort,
                onTap: () => unawaited(_saveAs()),
              ),
            ],
          ),
        ),
        if (_savedOf(mine) case final SavedStyle picked)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ZxButton(
              label: l.createDeleteStyleNamed(picked.row.name),
              kind: ZxButtonKind.text,
              icon: ZxIcons.trash,
              onPressed: () => unawaited(_delete(picked)),
            ),
          ),
        const SizedBox(height: space3),
        ZxSegmented<StylePart>(
          segments: <ZxSegment<StylePart>>[
            ZxSegment<StylePart>(StylePart.shape, l.createStyleShape),
            ZxSegment<StylePart>(StylePart.colour, l.createStyleColour),
            ZxSegment<StylePart>(StylePart.logo, l.createStyleLogo),
            ZxSegment<StylePart>(StylePart.frame, l.createStyleFrame),
          ],
          value: _part,
          onChanged: (StylePart p) => setState(() => _part = p),
        ),
        const SizedBox(height: space4),
        ...switch (_part) {
          StylePart.shape => _shape(context),
          StylePart.colour => _colour(context),
          StylePart.logo => _logo(context),
          StylePart.frame => _frame(context),
        },
      ],
    );
  }

  /// The saved style this design is, if any.
  SavedStyle? _savedOf(List<SavedStyle> mine) {
    for (final SavedStyle s in mine) {
      if (_same(s.design, d)) {
        return s;
      }
    }
    return null;
  }

  /// A preset keeps the frame's text of this code: it is the code's own.
  CodeDesign _apply(CodeDesign style) {
    // The error correction is the code's own too.
    final CodeDesign preset = style.copyWith(
      errorCorrection: () => d.errorCorrection,
    );
    final FrameDesign? frame = d.frame;
    if (frame == null || !frame.hasText) {
      return preset;
    }
    return preset.copyWith(
      frame: () => (preset.frame ?? const FrameDesign()).copyWith(
        above: frame.above,
        below: frame.below,
      ),
    );
  }

  /// Whether [a] is [b] apart from the frame's text and the error
  /// correction.
  static bool _same(CodeDesign a, CodeDesign b) {
    FrameDesign? plain(FrameDesign? f) => f?.copyWith(above: '', below: '');
    return a.copyWith(
          frame: () => plain(a.frame),
          errorCorrection: () => null,
        ) ==
        b.copyWith(frame: () => plain(b.frame), errorCorrection: () => null);
  }

  List<Widget> _shape(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return <Widget>[
      CreateLabelled(
        label: l.createModules,
        child: ZxSegmented<ModuleShape>(
          segments: <ZxSegment<ModuleShape>>[
            ZxSegment<ModuleShape>(ModuleShape.square, l.createShapeSquare),
            ZxSegment<ModuleShape>(ModuleShape.rounded, l.createShapeRounded),
            ZxSegment<ModuleShape>(ModuleShape.circle, l.createShapeDots),
          ],
          value: d.modules,
          onChanged: (ModuleShape s) => _set(d.copyWith(modules: s)),
        ),
      ),
      const SizedBox(height: space4),
      CreateLabelled(
        label: l.createEyes,
        child: ZxSegmented<FinderShape>(
          segments: <ZxSegment<FinderShape>>[
            ZxSegment<FinderShape>(FinderShape.square, l.createShapeSquare),
            ZxSegment<FinderShape>(FinderShape.rounded, l.createShapeRounded),
            ZxSegment<FinderShape>(FinderShape.circle, l.createShapeCircle),
          ],
          value: d.eyes,
          onChanged: (FinderShape s) => _set(d.copyWith(eyes: s)),
        ),
      ),
      const SizedBox(height: space4),
      ZxGroup(
        children: <Widget>[
          ZxRow(
            title: l.createQuietZone,
            detail: l.createQuietZoneDetail,
            trailing: ZxSwitch(
              value: d.quietZone,
              semanticLabel: l.createQuietZone,
              onChanged: (bool on) => _set(d.copyWith(quietZone: on)),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _colour(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final (Color, Color)? g = d.gradient;
    final double light = contrastRatio(d.lightest, d.ground);
    final double dark = contrastRatio(d.darkest, d.ground);
    final bool inverted =
        d.ground.computeLuminance() < d.darkest.computeLuminance();
    return <Widget>[
      CreateLabelled(
        label: l.createCodeColour,
        child: ZxSegmented<bool>(
          segments: <ZxSegment<bool>>[
            ZxSegment<bool>(false, l.createSolid),
            ZxSegment<bool>(true, l.createGradient),
          ],
          value: g != null,
          onChanged: (bool on) => _set(
            d.copyWith(
              gradient: () => on ? codeGradients.first : null,
              color: on ? codeGradients.first.$1 : codeColours.first,
            ),
          ),
        ),
      ),
      const SizedBox(height: space3),
      Wrap(
        spacing: space2,
        runSpacing: space2,
        children: <Widget>[
          if (g == null)
            for (final Color c in codeColours)
              Swatch(
                fill: c,
                label: l.createColourLabel(colorHex(c).substring(3)),
                selected: c == d.color,
                onTap: () => _set(d.copyWith(color: c)),
              )
          else
            for (final (Color, Color) gr in codeGradients)
              Swatch(
                fill: gr.$1,
                second: gr.$2,
                label: l.createColourLabel(
                  '${colorHex(gr.$1).substring(3)}–${colorHex(gr.$2).substring(3)}',
                ),
                selected: gr == g,
                onTap: () => _set(d.copyWith(gradient: () => gr, color: gr.$1)),
              ),
        ],
      ),
      if (g != null) ...<Widget>[
        const SizedBox(height: space4),
        CreateLabelled(
          label: l.createDirection,
          child: ZxSegmented<GradientDirection>(
            segments: <ZxSegment<GradientDirection>>[
              ZxSegment<GradientDirection>(
                GradientDirection.diagonal,
                l.createDiagonal,
              ),
              ZxSegment<GradientDirection>(
                GradientDirection.across,
                l.createAcross,
              ),
              ZxSegment<GradientDirection>(
                GradientDirection.down,
                l.createDown,
              ),
            ],
            value: d.direction,
            onChanged: (GradientDirection v) => _set(d.copyWith(direction: v)),
          ),
        ),
      ],
      const SizedBox(height: space4),
      CreateLabelled(
        label: l.createBackground,
        child: Wrap(
          spacing: space2,
          runSpacing: space2,
          children: <Widget>[
            for (final Color c in backgrounds)
              Swatch(
                fill: c,
                label: c.a == 0
                    ? l.createTransparent
                    : l.createColourLabel(colorHex(c).substring(3)),
                selected: c == d.background,
                onTap: () => _set(d.copyWith(background: c)),
              ),
          ],
        ),
      ),
      const SizedBox(height: space4),
      CreateNote(
        icon: inverted || dark < 3 ? ZxIcons.warn : ZxIcons.info,
        tone: inverted || dark < 3 ? CreateNoteTone.warn : CreateNoteTone.info,
        text: <String>[
          if (g == null)
            l.createContrastOne(dark.toStringAsFixed(1))
          else
            l.createContrastTwo(
              light.toStringAsFixed(1),
              dark.toStringAsFixed(1),
            ),
          l.createContrastAdvice,
        ].join(' '),
      ),
    ];
  }

  List<Widget> _logo(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final LogoDesign? logo = d.logo;
    Future<void> pick() async {
      final Uint8List? png;
      try {
        png = await ref.read(codeFilesProvider).pickLogo();
      } on FileTooLarge catch (e) {
        if (context.mounted) {
          showCreateNotice(context, l.fileTooLarge(e.name, e.limit.megabytes));
        }
        return;
      }
      if (png != null) {
        _set(
          d.copyWith(
            logo: () => LogoDesign(
              image: png,
              size: logo?.size ?? 0.22,
              clear: logo?.clear ?? true,
              round: logo?.round ?? false,
            ),
          ),
        );
      }
    }

    return <Widget>[
      CreateLabelled(
        label: l.createBuiltIn,
        child: Wrap(
          spacing: space2,
          runSpacing: space2,
          children: <Widget>[
            ZxChip(
              label: l.createNoLogo,
              selected: logo == null,
              onTap: () => _set(d.copyWith(logo: () => null)),
            ),
            for (final LogoSign s in LogoSign.values)
              ZxChip(
                label: switch (s) {
                  LogoSign.wifi => 'Wi‑Fi',
                  LogoSign.link => l.createKindLink,
                  LogoSign.phone => l.createKindPhone,
                  LogoSign.mail => l.createKindEmail,
                },
                selected: logo?.sign == s,
                onTap: () => _set(
                  d.copyWith(
                    logo: () => LogoDesign(
                      sign: s,
                      size: logo?.size ?? 0.22,
                      clear: logo?.clear ?? true,
                      round: logo?.round ?? false,
                    ),
                  ),
                ),
              ),
            ZxChip(
              label: l.createYourImage,
              selected: logo?.image != null,
              onTap: () => unawaited(pick()),
            ),
          ],
        ),
      ),
      if (logo != null) ...<Widget>[
        const SizedBox(height: space4),
        CreateLabelled(
          label: l.createLogoSize,
          child: ZxSegmented<double>(
            segments: <ZxSegment<double>>[
              for (final double s in logoSizes)
                ZxSegment<double>(s, '${(s * 100).round()} %'),
            ],
            value: logo.size,
            onChanged: (double s) =>
                _set(d.copyWith(logo: () => logo.copyWith(size: s))),
          ),
        ),
        const SizedBox(height: space4),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              title: l.createClearBehind,
              detail: l.createClearBehindDetail,
              trailing: ZxSwitch(
                value: logo.clear,
                semanticLabel: l.createClearBehind,
                onChanged: (bool on) =>
                    _set(d.copyWith(logo: () => logo.copyWith(clear: on))),
              ),
            ),
            ZxRow(
              title: l.createRoundLogo,
              detail: l.createRoundLogoDetail,
              trailing: ZxSwitch(
                value: logo.round,
                semanticLabel: l.createRoundLogo,
                onChanged: (bool on) =>
                    _set(d.copyWith(logo: () => logo.copyWith(round: on))),
              ),
            ),
          ],
        ),
        const SizedBox(height: space4),
        CreateNote(
          text: l.createLogoNote(switch (BarcodeLogo(
            const SignLogoImage(LogoSign.wifi),
            size: logo.size,
          ).neededErrorCorrection) {
            ErrorCorrection.medium => 'M',
            ErrorCorrection.quartile => 'Q',
            _ => 'H',
          }),
        ),
      ],
      if (widget.format.hasErrorCorrection) ...<Widget>[
        const SizedBox(height: space4),
        ErrorCorrectionRow(
          design: d,
          format: widget.format,
          fixed: widget.fixedErrorCorrection,
          onChanged: _set,
        ),
      ],
    ];
  }

  List<Widget> _frame(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final FrameDesign f = d.frame ?? const FrameDesign(card: false);
    void set(FrameDesign next) => _set(d.copyWith(frame: () => next));
    final FrameTemplate? template = FrameTemplate.of(d);
    String sample(FrameTemplate t) => switch (t) {
      FrameTemplate.none => '',
      FrameTemplate.scanMe => l.createScanMe,
      FrameTemplate.profile => widget.caption ?? l.createProfileSample,
      FrameTemplate.label => widget.caption ?? l.createLabelSample,
    };
    // Text no one wrote (a card's sample, the form's caption) is the
    // card's own: another card puts its own in its place.
    final Set<String> given = <String>{
      l.createScanMe,
      l.createProfileSample,
      l.createLabelSample,
      ?widget.caption,
    };
    CodeDesign written(CodeDesign design) {
      final FrameDesign? frame = design.frame;
      if (frame == null ||
          !<String>{'', ...given}.contains(frame.above.trim()) ||
          !<String>{'', ...given}.contains(frame.below.trim())) {
        return design;
      }
      return design.copyWith(frame: () => frame.look);
    }

    String name(FrameTemplate t) => switch (t) {
      FrameTemplate.none => l.createTemplateNone,
      FrameTemplate.scanMe => l.createScanMe,
      FrameTemplate.profile => l.createTemplateProfile,
      FrameTemplate.label => l.createTemplateLabel,
    };
    // The code with a card's look: its text, or the card's own.
    final CodeDesign mine = written(d);
    final CodeDesign own = mine.copyWith(
      frame: () => mine.frame?.hasText ?? false ? mine.frame : null,
    );
    return <Widget>[
      CreateLabelled(
        label: l.createCardStyle,
        child: SizedBox(
          height: 96,
          child: ListView(
            key: const ValueKey<String>('create-frame-templates'),
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              for (final FrameTemplate t in FrameTemplate.values)
                _PresetTile(
                  name: name(t),
                  // The code with this card, its text or the sample.
                  design: t.apply(own, sample(t)),
                  showFrame: true,
                  selected: template == t,
                  onTap: () => _set(t.apply(written(d), sample(t))),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: space4),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: _FrameText(
              key: const ValueKey<String>('create-frame-above'),
              label: l.createAbove,
              value: f.above,
              hint: l.createScanMe,
              onChanged: (String v) => set(f.copyWith(above: v)),
            ),
          ),
          const SizedBox(width: space3),
          Expanded(
            child: _FrameText(
              key: const ValueKey<String>('create-frame-below'),
              label: l.createBelow,
              value: f.below,
              onChanged: (String v) => set(f.copyWith(below: v)),
            ),
          ),
        ],
      ),
      const SizedBox(height: space4),
      CreateLabelled(
        label: l.createTextSize,
        child: ZxSegmented<FrameTextSize>(
          segments: const <ZxSegment<FrameTextSize>>[
            ZxSegment<FrameTextSize>(FrameTextSize.s, 'S'),
            ZxSegment<FrameTextSize>(FrameTextSize.m, 'M'),
            ZxSegment<FrameTextSize>(FrameTextSize.l, 'L'),
          ],
          value: f.textSize,
          onChanged: (FrameTextSize s) => set(f.copyWith(textSize: s)),
        ),
      ),
      const SizedBox(height: space4),
      CreateLabelled(
        label: l.createLettering,
        child: ZxSegmented<FrameLettering>(
          segments: <ZxSegment<FrameLettering>>[
            ZxSegment<FrameLettering>(FrameLettering.bold, l.createTextBold),
            ZxSegment<FrameLettering>(
              FrameLettering.regular,
              l.createTextRegular,
            ),
            ZxSegment<FrameLettering>(
              FrameLettering.spaced,
              l.createTextSpaced,
            ),
          ],
          value: f.lettering,
          onChanged: (FrameLettering v) => set(f.copyWith(lettering: v)),
        ),
      ),
      const SizedBox(height: space4),
      ZxGroup(
        children: <Widget>[
          ZxRow(
            title: l.createCard,
            detail: l.createCardDetail,
            trailing: ZxSwitch(
              value: f.card,
              semanticLabel: l.createCard,
              onChanged: (bool on) => set(f.copyWith(card: on)),
            ),
          ),
        ],
      ),
      if (f.card) ...<Widget>[
        const SizedBox(height: space4),
        CreateLabelled(
          label: l.createCardColour,
          child: Wrap(
            spacing: space2,
            runSpacing: space2,
            children: <Widget>[
              for (final Color c in cardColours)
                Swatch(
                  fill: c,
                  label: l.createColourLabel(colorHex(c).substring(3)),
                  selected: c == f.cardColor,
                  onTap: () => set(f.copyWith(cardColor: c)),
                ),
            ],
          ),
        ),
        const SizedBox(height: space4),
        CreateLabelled(
          label: l.createCorners,
          child: ZxSegmented<FrameCorners>(
            segments: <ZxSegment<FrameCorners>>[
              ZxSegment<FrameCorners>(FrameCorners.square, l.createShapeSquare),
              ZxSegment<FrameCorners>(FrameCorners.small, l.createSmall),
              ZxSegment<FrameCorners>(FrameCorners.large, l.createLarge),
            ],
            value: f.corners,
            onChanged: (FrameCorners c) => set(f.copyWith(corners: c)),
          ),
        ),
        const SizedBox(height: space4),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              title: l.createShadow,
              detail: l.createShadowDetail,
              trailing: ZxSwitch(
                value: f.shadow,
                semanticLabel: l.createShadow,
                onChanged: (bool on) => set(f.copyWith(shadow: on)),
              ),
            ),
          ],
        ),
      ],
    ];
  }
}

/// A text field of the frame that keeps its own controller.
class _FrameText extends StatefulWidget {
  const _FrameText({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    super.key,
  });

  final String label;
  final String value;
  final String? hint;
  final ValueChanged<String> onChanged;

  @override
  State<_FrameText> createState() => _FrameTextState();
}

class _FrameTextState extends State<_FrameText> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(_FrameText oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A preset or Reset changed the text.
    if (widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ZxTextField(
    label: widget.label,
    controller: _controller,
    hint: widget.hint,
    onChanged: widget.onChanged,
  );
}

/// A saved style: a small code in it over its name; without a design, the
/// button that saves the style.
class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.name,
    required this.onTap,
    this.design,
    this.selected = false,
    this.showFrame = false,
  });

  final String name;
  final CodeDesign? design;
  final bool selected;

  /// Draw the design's frame too: a card template.
  final bool showFrame;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final CodeDesign? design = this.design;
    final Widget tile = Tappable(
      onTap: onTap,
      selected: design == null ? null : selected,
      semanticLabel: name,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: SizedBox(
          width: 72,
          child: Column(
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(4),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: design == null ? c.raised : const Color(0xFFFFFFFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(radiusMd),
                    side: selected
                        ? BorderSide(
                            color: zx.highContrast ? c.lockInk : zx.accent.fill,
                            width: 2.5,
                          )
                        : BorderSide(color: c.line, width: zx.edgeWidth),
                  ),
                ),
                child: design == null
                    ? ScannerIcon(ZxIcons.plus, size: 22, color: c.ink)
                    : showFrame
                    // Drawn larger and fitted: the card and its text are
                    // taller than the code.
                    ? FittedBox(
                        child: CodeImage(
                          spec: _sample,
                          style: design.toStyle(),
                          size: 120,
                        ),
                      )
                    : CodeImage(
                        spec: _sample,
                        style: design
                            .copyWith(frame: () => null, quietZone: false)
                            .toStyle(),
                        size: 52,
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: zx.text.label.copyWith(
                  letterSpacing: 0,
                  color: selected ? c.ink : c.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: space2),
      child: tile,
    );
  }
}

/// A round colour to pick: a ring around the picked one.
class Swatch extends StatelessWidget {
  const Swatch({
    required this.fill,
    required this.label,
    required this.selected,
    required this.onTap,
    this.second,
    super.key,
  });

  final Color fill;

  /// The second colour of a gradient.
  final Color? second;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool clear = fill.a == 0;
    return Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      tooltip: label,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => Container(
        width: 44,
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? (zx.highContrast ? c.lockInk : zx.accent.fill)
                : const Color(0x00000000),
            width: 2.5,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: clear ? c.raised : (second == null ? fill : null),
            gradient: second == null
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[fill, second!],
                  ),
            border: Border.all(color: c.line, width: zx.edgeWidth),
          ),
          child: clear
              ? Center(
                  child: ScannerIcon(
                    ZxIcons.close,
                    size: 18,
                    color: c.inkMuted,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Save as a style (board ZxsCreatePreset): a name, whether the logo and
/// the text go with it, and whether new codes start with it.
class SaveStyleSheet extends StatefulWidget {
  const SaveStyleSheet({required this.design, required this.onSave, super.key});

  final CodeDesign design;
  final Future<void> Function(String name, CodeDesign design, bool isDefault)
  onSave;

  @override
  State<SaveStyleSheet> createState() => _SaveStyleSheetState();
}

class _SaveStyleSheetState extends State<SaveStyleSheet> {
  final TextEditingController _name = TextEditingController();
  bool _logo = true;
  bool _text = false;
  bool _default = false;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  CodeDesign get _design {
    CodeDesign d = widget.design;
    if (!_logo) {
      d = d.copyWith(logo: () => null);
    }
    if (!_text && d.frame != null) {
      d = d.copyWith(
        frame: () => d.frame!.copyWith(above: '', below: ''),
      );
    }
    return d;
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _tried = true);
      return;
    }
    await widget.onSave(name, _design, _default);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final bool hasLogo = widget.design.logo != null;
    final bool hasText = widget.design.frame?.hasText ?? false;
    return CreateSheet(
      title: l.createSaveStyle,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(radiusMd),
                border: Border.all(color: zx.colors.line),
              ),
              child: CodeImage(
                spec: _sample,
                style: _design
                    .copyWith(frame: () => null, quietZone: false)
                    .toStyle(),
                size: 60,
              ),
            ),
            const SizedBox(width: space3),
            Expanded(
              child: ZxTextField(
                key: const ValueKey<String>('create-style-name'),
                label: l.createFieldName,
                controller: _name,
                error: _tried && _name.text.trim().isEmpty
                    ? l.createProblemEmpty
                    : null,
                onChanged: (String _) => setState(() {}),
                onSubmitted: (String _) => unawaited(_save()),
              ),
            ),
          ],
        ),
        ZxGroup(
          children: <Widget>[
            if (hasLogo)
              ZxRow(
                title: l.createKeepLogo,
                trailing: ZxSwitch(
                  value: _logo,
                  semanticLabel: l.createKeepLogo,
                  onChanged: (bool on) => setState(() => _logo = on),
                ),
              ),
            if (hasText)
              ZxRow(
                title: l.createKeepText,
                detail: l.createKeepTextDetail,
                trailing: ZxSwitch(
                  value: _text,
                  semanticLabel: l.createKeepText,
                  onChanged: (bool on) => setState(() => _text = on),
                ),
              ),
            ZxRow(
              title: l.createUseForNew,
              detail: l.createUseForNewDetail,
              trailing: ZxSwitch(
                value: _default,
                semanticLabel: l.createUseForNew,
                onChanged: (bool on) => setState(() => _default = on),
              ),
            ),
          ],
        ),
        ZxButton(
          label: l.createSaveStyleButton,
          kind: ZxButtonKind.primary,
          large: true,
          expand: true,
          onPressed: () => unawaited(_save()),
        ),
      ],
    );
  }
}

/// The style of a code on its own page, on phones (board ZxsCreateStyle):
/// the code on top, the controls under it. Done returns the style.
class StylePage extends ConsumerStatefulWidget {
  const StylePage({
    required this.design,
    required this.spec,
    this.format = BarcodeFormat.qrCode,
    this.caption,
    super.key,
  });

  final CodeDesign design;

  /// The code's format, also while its form has problems.
  final BarcodeFormat format;

  /// The text the form suggests under the code.
  final String? caption;

  /// The code being styled; `null` while its form has problems.
  final CodeSpec? spec;

  @override
  ConsumerState<StylePage> createState() => _StylePageState();
}

class _StylePageState extends ConsumerState<StylePage> {
  late CodeDesign _design = widget.design;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: <Widget>[
                  ZxIconButton(
                    icon: ZxIcons.close,
                    tooltip: l.createClose,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: space3),
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        l.createStyle,
                        style: zx.text.title.copyWith(color: zx.colors.ink),
                      ),
                    ),
                  ),
                  ZxButton(
                    label: l.createReset,
                    kind: ZxButtonKind.text,
                    onPressed: () =>
                        setState(() => _design = const CodeDesign()),
                  ),
                  const SizedBox(width: space1),
                  ZxButton(
                    label: l.createDone,
                    kind: ZxButtonKind.ink,
                    onPressed: () => Navigator.of(context).pop(_design),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: <Widget>[
                  StyleStage(spec: widget.spec, design: _design),
                  const SizedBox(height: space4),
                  StyleControls(
                    design: _design,
                    onChanged: (CodeDesign d) => setState(() => _design = d),
                    format: widget.spec?.format ?? widget.format,
                    fixedErrorCorrection: widget.spec?.errorCorrection,
                    caption: widget.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The code drawn large in its style, on the page's ground.
class StyleStage extends StatelessWidget {
  const StyleStage({
    required this.spec,
    required this.design,
    this.size = 176,
    this.below,
    super.key,
  });

  final CodeSpec? spec;
  final CodeDesign design;
  final double size;

  /// Shown under the code: whether it reads.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: space5),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: c.line),
      ),
      child: Column(
        children: <Widget>[
          CodeImage(
            spec: (spec ?? _sample).withErrorCorrection(
              design.errorCorrectionFor((spec ?? _sample).format),
            ),
            style: design.toStyle(),
            size: size,
            semanticLabel: context.l10n.createPreviewLabel,
          ),
          if (below != null) ...<Widget>[
            const SizedBox(height: space3),
            below!,
          ],
        ],
      ),
    );
  }
}

/// Opens the style page and returns the style chosen, or `null`.
Future<CodeDesign?> editStyle(
  BuildContext context, {
  required CodeDesign design,
  required CodeSpec? spec,
  BarcodeFormat format = BarcodeFormat.qrCode,
  String? caption,
}) => Navigator.of(context, rootNavigator: true).push<CodeDesign>(
  MaterialPageRoute<CodeDesign>(
    fullscreenDialog: true,
    builder: (BuildContext context) =>
        StylePage(design: design, spec: spec, format: format, caption: caption),
  ),
);
