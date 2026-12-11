import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../platform/capabilities.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/large_content.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../import/sources_sheet.dart';
import '../scan/camera_hold.dart';

/// A page of the first run.
enum OnboardingStep {
  /// What the app does: real codes in a fan.
  welcome,

  /// Your codes are yours: on the device, offline, nothing tracked.
  private,

  /// The camera, with a way out to photos and files. Only where the app
  /// opens on the camera.
  camera,
}

/// The first-run pages (board ZxsOnboarding), shown once: Skip and the end
/// both mark onboarding done and open Scan.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _index = 0;

  List<OnboardingStep> get _steps => <OnboardingStep>[
    OnboardingStep.welcome,
    OnboardingStep.private,
    if (ref.watch(capabilitiesProvider).startsOnCamera) OnboardingStep.camera,
  ];

  /// Ends onboarding on Scan; [sources] (Not now) keeps the camera closed
  /// there until the user starts it, and opens photos and files.
  void _finish({bool sources = false}) {
    if (sources) {
      ref.read(cameraHeldProvider.notifier).hold();
      ref.read(sourcesRequestedProvider.notifier).request();
    }
    ref.read(onboardedProvider.notifier).finish();
    context.go(AppSection.scan.path);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final List<OnboardingStep> steps = _steps;
    final OnboardingStep step = steps[_index];
    final bool last = _index == steps.length - 1;
    final (String title, String body) = switch (step) {
      OnboardingStep.welcome => (
        l10n.settingsOnboardingWelcome,
        l10n.settingsOnboardingWelcomeBody,
      ),
      OnboardingStep.private => (
        l10n.settingsOnboardingPrivate,
        l10n.settingsOnboardingPrivateBody,
      ),
      OnboardingStep.camera => (
        l10n.settingsOnboardingCamera,
        l10n.settingsOnboardingCameraBody,
      ),
    };
    final Widget art = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: switch (step) {
          OnboardingStep.welcome => const _CodeFan(),
          OnboardingStep.private => const _Promises(),
          OnboardingStep.camera => const _CameraArt(),
        },
      ),
    );
    // With large text the page scrolls and the picture keeps a fixed
    // height, so the words and buttons are never cut.
    final bool large = isLargeText(context);
    Widget page(Widget child) =>
        large ? SingleChildScrollView(child: child) : child;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: page(
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: 48,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: step == OnboardingStep.camera
                            ? null
                            : ZxButton(
                                label: l10n.settingsOnboardingSkip,
                                kind: ZxButtonKind.text,
                                onPressed: _finish,
                              ),
                      ),
                    ),
                    if (large)
                      SizedBox(height: 160, child: art)
                    else
                      Expanded(child: art),
                    const SizedBox(height: space5),
                    Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        title,
                        style: zx.text.largeTitle.copyWith(color: c.ink),
                      ),
                    ),
                    const SizedBox(height: space2),
                    Text(body, style: zx.text.body.copyWith(color: c.inkMuted)),
                    const SizedBox(height: space6),
                    _Dots(index: _index, count: steps.length),
                    const SizedBox(height: space4),
                    if (step == OnboardingStep.camera) ...<Widget>[
                      ZxButton(
                        label: l10n.settingsOnboardingCamera,
                        icon: ZxIcons.camera,
                        kind: ZxButtonKind.primary,
                        large: true,
                        expand: true,
                        // The camera asks as it opens on Scan.
                        onPressed: _finish,
                      ),
                      const SizedBox(height: space2),
                      ZxButton(
                        label: l10n.settingsOnboardingNotNow,
                        kind: ZxButtonKind.text,
                        expand: true,
                        onPressed: () => _finish(sources: true),
                      ),
                    ] else
                      ZxButton(
                        label: last
                            ? l10n.settingsOnboardingStart
                            : l10n.settingsOnboardingContinue,
                        kind: ZxButtonKind.primary,
                        large: true,
                        expand: true,
                        onPressed: last
                            ? _finish
                            : () => setState(() => _index++),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which step of how many: the current one is a wide ink bar.
class _Dots extends StatelessWidget {
  const _Dots({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    return Semantics(
      label: context.l10n.settingsOnboardingStep(index + 1, count),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (int i = 0; i < count; i++)
            AnimatedContainer(
              duration: motion(context, motionBase),
              curve: easeStandard,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == index ? c.ink : c.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}

/// A code on a white card with a soft shadow.
class _CodeCard extends StatelessWidget {
  const _CodeCard({
    required this.child,
    required this.padding,
    required this.radius,
  });

  final Widget child;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x2E0E1218),
          blurRadius: 40,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: child,
  );
}

/// A code drawn by the library; nothing where it cannot be drawn.
Widget _code(
  String data,
  double width, {
  BarcodeWriter? writer,
  BarcodeStyle style = BarcodeStyle.classic,
}) => BarcodeView(
  data,
  writer: writer ?? const BarcodeWriter(BarcodeFormat.qrCode),
  style: style,
  width: width,
  errorBuilder: (BuildContext context, BarcodeWriteException e) =>
      SizedBox.square(dimension: width),
);

/// Three real codes in a fan: a link, a product and a Wi‑Fi network.
class _CodeFan extends StatelessWidget {
  const _CodeFan();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 380,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Transform.translate(
            offset: const Offset(-96, 26),
            child: Transform.rotate(
              angle: -10 * math.pi / 180,
              child: _CodeCard(
                padding: 10,
                radius: 18,
                child: _code('https://pub.dev/packages/flutter_zxing', 118),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(98, 30),
            child: Transform.rotate(
              angle: 9 * math.pi / 180,
              child: _CodeCard(
                padding: 12,
                radius: 18,
                child: _code(
                  '5901234123457',
                  138,
                  writer: const BarcodeWriter(BarcodeFormat.ean13),
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: _CodeCard(
              padding: 14,
              radius: 26,
              child: _code(
                'WIFI:T:WPA;S:Studio 5G;P:correct-horse;;',
                170,
                style: BarcodeStyle.lagoon,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The three promises of the second step under a shield.
class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return SizedBox(
      width: 360,
      child: Column(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 112,
              height: 112,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.lockSoft,
                borderRadius: BorderRadius.circular(36),
              ),
              child: ScannerIcon(ZxIcons.shield, size: 56, color: c.lockInk),
            ),
          ),
          const SizedBox(height: 22),
          for (final (ScannerIconData icon, String title, String detail)
              in <(ScannerIconData, String, String)>[
                (
                  ZxIcons.history,
                  l10n.settingsOnboardingDevice,
                  l10n.settingsOnboardingDeviceDetail,
                ),
                (
                  ZxIcons.globe,
                  l10n.settingsOnboardingOffline,
                  l10n.settingsOnboardingOfflineDetail,
                ),
                (
                  ZxIcons.eyeOff,
                  l10n.settingsOnboardingTracking,
                  l10n.settingsOnboardingTrackingDetail,
                ),
              ])
            Padding(
              padding: const EdgeInsets.only(bottom: space4),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ZxIconTile(icon, tone: ZxTileTone.brand),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: zx.text.bodyStrong.copyWith(color: c.ink),
                          ),
                          Text(
                            detail,
                            style: zx.text.rowDetail.copyWith(
                              color: c.inkMuted,
                              fontSize: 14,
                              height: 20 / 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A code in the brackets of a camera, on the camera's dark ground.
class _CameraArt extends StatelessWidget {
  const _CameraArt();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 340,
      height: 340,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: const RadialGradient(
          center: Alignment(-0.4, -0.6),
          radius: 1.2,
          colors: <Color>[
            Color(0xFF3A4250),
            Color(0xFF161A21),
            Color(0xFF0B0E13),
          ],
          stops: <double>[0, 0.6, 1],
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x470E1218),
            blurRadius: 60,
            offset: Offset(0, 24),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Transform.rotate(
            angle: -7 * math.pi / 180,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F5EF),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: _code('https://pub.dev/packages/flutter_zxing', 116),
            ),
          ),
          const Positioned.fill(child: CustomPaint(painter: _Brackets())),
        ],
      ),
    ),
  );
}

/// The four white corners of the scanner's frame, 200 wide in a 340 box.
class _Brackets extends CustomPainter {
  const _Brackets();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 340;
    final Paint paint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * s
      ..strokeCap = StrokeCap.round;
    const double near = 70, far = 270, arm = 40, r = 16;
    for (final (double x, double y, double dx, double dy)
        in <(double, double, double, double)>[
          (near, near, 1, 1),
          (far, near, -1, 1),
          (far, far, -1, -1),
          (near, far, 1, -1),
        ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x * s, (y + dy * arm) * s)
          ..lineTo(x * s, (y + dy * r) * s)
          ..quadraticBezierTo(x * s, y * s, (x + dx * r) * s, y * s)
          ..lineTo((x + dx * arm) * s, y * s),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Brackets oldDelegate) => false;
}
