import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon, ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../data/db/database.dart';
import '../../data/library.dart';
import '../../data/providers.dart';
import '../../platform/code_files.dart';
import '../../platform/code_maker.dart';
import '../../platform/file_limits.dart';
import '../../ui/buttons.dart';
import '../../ui/color_picker.dart';
import '../../ui/controls.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/slider.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'code_design.dart';
import 'code_image.dart';
import 'colours.dart';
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
    this.quietStandard = 4,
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

  /// The quiet zone the code's format needs, in modules: marked on the
  /// slider, and what the design's `null` means. A QR code's by default.
  final int quietStandard;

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
                  selected: _same(_apply(s.design), d),
                  onTap: () => _set(_apply(s.design)),
                ),
              for (final MapEntry<String, CodeDesign> e
                  in builtInDesigns.entries)
                _PresetTile(
                  name: e.key,
                  design: e.value,
                  selected: _same(_apply(e.value), d),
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
            ZxSegment<StylePart>(
              StylePart.shape,
              l.createStyleShape,
              icon: ZxIcons.qr,
            ),
            ZxSegment<StylePart>(
              StylePart.colour,
              l.createStyleColour,
              icon: ZxIcons.palette,
            ),
            ZxSegment<StylePart>(
              StylePart.logo,
              l.createStyleLogo,
              icon: ZxIcons.logo,
            ),
            ZxSegment<StylePart>(
              StylePart.frame,
              l.createStyleFrame,
              icon: ZxIcons.frame,
            ),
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
  /// So are the logo, and the frame when the preset has none: a preset
  /// changes the look, not what the code shows.
  CodeDesign _apply(CodeDesign style) {
    // The error correction is the code's own too.
    final CodeDesign preset = style.copyWith(
      errorCorrection: () => d.errorCorrection,
      logo: () => d.logo ?? style.logo,
      frame: () => style.frame ?? d.frame,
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
        child: ZxPictureChoice<ModuleShape>(
          semanticLabel: l.createModules,
          segments: <ZxSegment<ModuleShape>>[
            ZxSegment<ModuleShape>(
              ModuleShape.square,
              l.createShapeSquare,
              icon: ZxIcons.modulesSquare,
            ),
            ZxSegment<ModuleShape>(
              ModuleShape.rounded,
              l.createShapeRounded,
              icon: ZxIcons.modulesRounded,
            ),
            ZxSegment<ModuleShape>(
              ModuleShape.circle,
              l.createShapeDots,
              icon: ZxIcons.modulesDots,
            ),
          ],
          value: d.modules,
          onChanged: (ModuleShape s) => _set(d.copyWith(modules: s)),
        ),
      ),
      const SizedBox(height: space4),
      CreateLabelled(
        label: l.createEyes,
        child: ZxPictureChoice<FinderShape>(
          semanticLabel: l.createEyes,
          segments: <ZxSegment<FinderShape>>[
            ZxSegment<FinderShape>(
              FinderShape.square,
              l.createShapeSquare,
              icon: ZxIcons.eyeSquare,
            ),
            ZxSegment<FinderShape>(
              FinderShape.rounded,
              l.createShapeRounded,
              icon: ZxIcons.eyeRounded,
            ),
            ZxSegment<FinderShape>(
              FinderShape.circle,
              l.createShapeCircle,
              icon: ZxIcons.eyeCircle,
            ),
          ],
          value: d.eyes,
          onChanged: (FinderShape s) => _set(d.copyWith(eyes: s)),
        ),
      ),
      const SizedBox(height: space4),
      _quietZone(l),
    ];
  }

  /// The quiet zone in modules, the format's standard one marked.
  Widget _quietZone(AppLocalizations l) {
    final int standard = widget.quietStandard;
    final int top = standard > quietZoneMax ? standard : quietZoneMax;
    final int value = (d.quietZone ?? standard).clamp(0, top);
    String words(double v) {
      final int n = v.round();
      final String modules = l.createQuietZoneModules(n);
      return n == standard ? l.createQuietZoneStandard(modules) : modules;
    }

    return SliderRow(
      label: l.createQuietZone,
      value: words(value.toDouble()),
      note: l.createQuietZoneDetail,
      child: ZxSlider(
        key: const ValueKey<String>('create-quiet-zone'),
        value: value.toDouble(),
        min: 0,
        max: top.toDouble(),
        step: 1,
        mark: standard.toDouble(),
        semanticLabel: l.createQuietZone,
        valueLabel: words,
        onChanged: (double v) {
          final int n = v.round();
          _set(d.copyWith(quietZone: () => n == standard ? null : n));
        },
      ),
    );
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
      if (g == null)
        CreateColourPicker(
          key: const ValueKey<String>('create-code-colour'),
          value: d.color,
          label: l.createCodeColour,
          palette: codeColours,
          onChanged: (Color c) => _set(d.copyWith(color: c)),
        )
      else ...<Widget>[
        Wrap(
          spacing: space2,
          runSpacing: space2,
          children: <Widget>[
            for (final (Color, Color) gr in codeGradients)
              ZxSwatch(
                fill: gr.$1,
                second: gr.$2,
                label: l.createColourLabel(
                  '${colorDigits(gr.$1)}–${colorDigits(gr.$2)}',
                ),
                selected: gr == g,
                onTap: () => _set(d.copyWith(gradient: () => gr, color: gr.$1)),
              ),
          ],
        ),
        const SizedBox(height: space3),
        Wrap(
          spacing: space2,
          runSpacing: space2,
          children: <Widget>[
            CreateColourButton(
              key: const ValueKey<String>('create-gradient-start'),
              value: g.$1,
              label: l.createGradientStart,
              onChanged: (Color c) =>
                  _set(d.copyWith(gradient: () => (c, g.$2), color: c)),
            ),
            CreateColourButton(
              key: const ValueKey<String>('create-gradient-end'),
              value: g.$2,
              label: l.createGradientEnd,
              onChanged: (Color c) =>
                  _set(d.copyWith(gradient: () => (g.$1, c))),
            ),
          ],
        ),
      ],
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
        child: CreateColourPicker(
          key: const ValueKey<String>('create-background'),
          value: d.background,
          label: l.createBackground,
          palette: groundColours,
          extras: <ZxColorExtra>[
            ZxColorExtra(
              label: l.createTransparent,
              fill: const Color(0x00000000),
              selected: d.background.a == 0,
              onTap: () =>
                  _set(d.copyWith(background: const Color(0x00000000))),
            ),
          ],
          onChanged: (Color c) => _set(d.copyWith(background: c)),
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
              size: logo?.size ?? logoSize,
              clear: logo?.clear ?? true,
              round: logo?.round ?? false,
              color: logo?.color,
            ),
          ),
        );
      }
    }

    LogoDesign keep(LogoDesign next) => LogoDesign(
      sign: next.sign,
      image: next.image,
      size: logo?.size ?? logoSize,
      clear: logo?.clear ?? true,
      round: logo?.round ?? false,
      color: logo?.color,
    );
    final Color plate = logo?.color ?? d.color;
    final double size = (logo?.size ?? logoSize).clamp(logoMin, logoMax);
    String percent(double v) => '${(v * 100).round()} %';
    return <Widget>[
      CreateLabelled(
        label: l.createBuiltIn,
        child: SizedBox(
          // Two rows that scroll sideways.
          height: 44 * 2 + space2,
          child: GridView.count(
            key: const ValueKey<String>('create-logo-signs'),
            scrollDirection: Axis.horizontal,
            crossAxisCount: 2,
            mainAxisSpacing: space2,
            crossAxisSpacing: space2,
            children: <Widget>[
              _LogoTile(
                label: l.createNoLogo,
                selected: logo == null,
                icon: ZxIcons.close,
                onTap: () => _set(d.copyWith(logo: () => null)),
              ),
              _LogoTile(
                label: l.createYourImage,
                selected: logo?.image != null,
                icon: ZxIcons.image,
                onTap: () => unawaited(pick()),
              ),
              for (final LogoSign s in LogoSign.values)
                _LogoTile(
                  label: signName(l, s),
                  selected: logo?.sign == s,
                  sign: s,
                  plate: plate,
                  onTap: () =>
                      _set(d.copyWith(logo: () => keep(LogoDesign(sign: s)))),
                ),
            ],
          ),
        ),
      ),
      if (logo != null) ...<Widget>[
        const SizedBox(height: space4),
        SliderRow(
          label: l.createLogoSize,
          value: percent(size),
          child: ZxSlider(
            key: const ValueKey<String>('create-logo-size'),
            value: size,
            min: logoMin,
            max: logoMax,
            step: 0.01,
            semanticLabel: l.createLogoSize,
            valueLabel: percent,
            onChanged: (double v) =>
                _set(d.copyWith(logo: () => logo.copyWith(size: v))),
          ),
        ),
        const SizedBox(height: space2),
        CreateNote(
          text: l.createLogoNote(switch (BarcodeLogo(
            const SignLogoImage(LogoSign.wifi),
            size: size,
          ).neededErrorCorrection) {
            ErrorCorrection.medium => 'M',
            ErrorCorrection.quartile => 'Q',
            _ => 'H',
          }),
        ),
        if (logo.sign != null) ...<Widget>[
          const SizedBox(height: space4),
          CreateLabelled(
            label: l.createLogoColour,
            child: CreateColourPicker(
              key: const ValueKey<String>('create-logo-colour'),
              value: plate,
              label: l.createLogoColour,
              palette: logoColours,
              extras: <ZxColorExtra>[
                ZxColorExtra(
                  label: l.createSameAsCode,
                  fill: d.color,
                  icon: ZxIcons.link,
                  selected: logo.color == null,
                  onTap: () => _set(
                    d.copyWith(logo: () => logo.copyWith(color: () => null)),
                  ),
                ),
              ],
              onChanged: (Color c) =>
                  _set(d.copyWith(logo: () => logo.copyWith(color: () => c))),
            ),
          ),
        ],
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
      SliderRow(
        label: l.createTextSize,
        value: '${(f.textSize * 100).round()} %',
        child: ZxSlider(
          key: const ValueKey<String>('create-text-size'),
          value: f.textSize.clamp(frameTextMin, frameTextMax),
          min: frameTextMin,
          max: frameTextMax,
          step: 0.01,
          mark: frameTextSize,
          semanticLabel: l.createTextSize,
          valueLabel: (double v) => '${(v * 100).round()} %',
          onChanged: (double v) => set(f.copyWith(textSize: v)),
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
          child: CreateColourPicker(
            key: const ValueKey<String>('create-card-colour'),
            value: f.cardColor,
            label: l.createCardColour,
            palette: groundColours,
            onChanged: (Color c) => set(f.copyWith(cardColor: c)),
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
                            .copyWith(frame: () => null, quietZone: () => 0)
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

/// The name of a built-in logo, for its tile.
String signName(AppLocalizations l, LogoSign sign) => switch (sign) {
  LogoSign.wifi => l.createKindWifi,
  LogoSign.link => l.createKindLink,
  LogoSign.web => l.createLogoWeb,
  LogoSign.phone => l.createKindPhone,
  LogoSign.mail => l.createKindEmail,
  LogoSign.message => l.createLogoMessage,
  LogoSign.location => l.createKindGeo,
  LogoSign.contact => l.createKindContact,
  LogoSign.payment => l.createKindPayment,
  LogoSign.calendar => l.createKindEvent,
  // The services' own names.
  LogoSign.telegram => 'Telegram',
  LogoSign.whatsapp => 'WhatsApp',
  LogoSign.instagram => 'Instagram',
  LogoSign.facebook => 'Facebook',
  LogoSign.messenger => 'Messenger',
  LogoSign.viber => 'Viber',
  LogoSign.signal => 'Signal',
  LogoSign.x => 'X',
  LogoSign.youtube => 'YouTube',
  LogoSign.tiktok => 'TikTok',
  LogoSign.linkedin => 'LinkedIn',
};

/// A logo to pick, 44 wide: a built-in [sign] on its plate, or an [icon]
/// (none, your image); ringed when chosen.
class _LogoTile extends StatelessWidget {
  const _LogoTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.sign,
    this.plate = signPlateColor,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final LogoSign? sign;
  final Color plate;
  final ScannerIconData? icon;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final LogoSign? sign = this.sign;
    return Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      tooltip: label,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: ShapeDecoration(
            color: c.raised,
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
          alignment: Alignment.center,
          child: sign == null
              ? ScannerIcon(icon!, size: 20, color: c.ink)
              : CustomPaint(
                  size: const Size.square(30),
                  painter: SignPainter(sign, plate),
                ),
        ),
      ),
    );
  }
}

/// A slider under its label, its value at the end of the label, and an
/// optional note under it.
class SliderRow extends StatelessWidget {
  const SliderRow({
    required this.label,
    required this.value,
    required this.child,
    this.note,
    super.key,
  });

  final String label;
  final String value;
  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The slider says both to screen readers.
        ExcludeSemantics(
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: zx.text.label.copyWith(color: c.inkMuted),
                ),
              ),
              Text(
                value,
                style: zx.text.label.copyWith(letterSpacing: 0, color: c.ink),
              ),
            ],
          ),
        ),
        child,
        if (note != null)
          Text(note!, style: zx.text.rowDetail.copyWith(color: c.inkMuted)),
      ],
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
                    .copyWith(frame: () => null, quietZone: () => 0)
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

  /// The quiet zone the code's format needs, once it is encoded.
  int _quietStandard = 4;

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
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final Widget stage = StyleStage(
                    spec: widget.spec,
                    design: _design,
                    onEncoded: (BarcodeSymbol? symbol, Object? _) {
                      if (symbol != null &&
                          symbol.quietZone != _quietStandard) {
                        setState(() => _quietStandard = symbol.quietZone);
                      }
                    },
                  );
                  final Widget controls = StyleControls(
                    design: _design,
                    quietStandard: _quietStandard,
                    onChanged: (CodeDesign d) => setState(() => _design = d),
                    format: widget.spec?.format ?? widget.format,
                    fixedErrorCorrection: widget.spec?.errorCorrection,
                    caption: widget.caption,
                  );
                  // A phone turned to landscape: the code stays in sight
                  // beside the controls instead of scrolling away above
                  // them.
                  if (box.maxWidth > box.maxHeight &&
                      box.maxHeight < shortLayoutMaxHeight) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 4, 8, 20),
                            child: stage,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(12, 4, 20, 32),
                            children: <Widget>[controls],
                          ),
                        ),
                      ],
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: <Widget>[
                      stage,
                      const SizedBox(height: space4),
                      controls,
                    ],
                  );
                },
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
    this.onEncoded,
    super.key,
  });

  final CodeSpec? spec;
  final CodeDesign design;
  final double size;

  /// Called with the symbol shown, as [CodeImage.onEncoded].
  final void Function(BarcodeSymbol? symbol, Object? error)? onEncoded;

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
            onEncoded: onEncoded,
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
