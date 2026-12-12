import 'package:flutter_zxing/scanner.dart' show LinkService, ScannerIconData;

import '../../ui/icons.dart';
import 'code_design.dart';
import 'logo_image.dart';

/// The built-in logo of [service], if the app draws one.
LogoSign? serviceSign(LinkService service) => switch (service) {
  LinkService.whatsApp => LogoSign.whatsapp,
  LinkService.telegram => LogoSign.telegram,
  LinkService.signal => LogoSign.signal,
  LinkService.instagram => LogoSign.instagram,
  LinkService.facebook => LogoSign.facebook,
  LinkService.x => LogoSign.x,
  LinkService.linkedIn => LogoSign.linkedin,
  LinkService.tikTok => LogoSign.tiktok,
  LinkService.youTube => LogoSign.youtube,
  _ => null,
};

/// The icon of [service] in lists: its logo's glyph, or a link.
ScannerIconData serviceIcon(LinkService service) =>
    switch (serviceSign(service)) {
      final LogoSign sign => signIcon(sign),
      null => ZxIcons.link,
    };

/// The logo of a service's profile code: a fifth of the code, as in
/// Telegram's own, which keeps error correction at Q
/// (`BarcodeLogo.neededErrorCorrection`) and the code the service makes.
const double profileLogoSize = 0.2;

/// A new code of [service] made to look like the service's own profile
/// code: [base] (the default style; Soft instead of the classic one) with the
/// service's round logo in the middle and a profile card with [caption],
/// the handle, under the code. Colours, shapes and error correction of
/// [base] stay. [base] itself when the app has no logo for [service].
CodeDesign servicePreset(
  CodeDesign base,
  LinkService service, {
  required String caption,
}) {
  final LogoSign? sign = serviceSign(service);
  if (sign == null) {
    return base;
  }
  // Rounded modules and eyes, as Telegram's own profile code.
  final CodeDesign look = base == const CodeDesign()
      ? builtInDesigns['Soft']!
      : base;
  return look.copyWith(
    logo: () => LogoDesign(
      sign: sign,
      size: look.logo?.size ?? profileLogoSize,
      round: true,
      // In the code's colour, as messengers draw it on their profile codes;
      // another colour is picked in Style.
    ),
    frame: () => FrameTemplate.profile.frame!.copyWith(below: caption),
  );
}
