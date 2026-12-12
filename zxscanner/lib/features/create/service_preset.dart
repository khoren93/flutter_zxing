import 'package:flutter/painting.dart';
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

/// The plate of a service's logo: the kind of colour people know the
/// service by; the general signs follow the code's colour.
Color? signColour(LogoSign sign) => switch (sign) {
  LogoSign.telegram => const Color(0xFF229ED9),
  LogoSign.whatsapp => const Color(0xFF1FA855),
  LogoSign.signal => const Color(0xFF3A76F0),
  LogoSign.instagram => const Color(0xFFC13584),
  LogoSign.facebook => const Color(0xFF1877F2),
  LogoSign.messenger => const Color(0xFF0084FF),
  LogoSign.viber => const Color(0xFF7360F2),
  LogoSign.x || LogoSign.tiktok => const Color(0xFF0E1218),
  LogoSign.youtube => const Color(0xFFDC2626),
  LogoSign.linkedin => const Color(0xFF0A66C2),
  _ => null,
};

/// The logo of a service's profile code: a fifth of the code, as in
/// Telegram's own, which keeps error correction at Q
/// (`BarcodeLogo.neededErrorCorrection`) and the code the service makes.
const double profileLogoSize = 0.2;

/// A new code of [service] made to look like the service's own profile
/// code: [base] (the default style, or the classic one) with the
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
  return base.copyWith(
    logo: () => LogoDesign(
      sign: sign,
      size: base.logo?.size ?? profileLogoSize,
      round: true,
      color: signColour(sign),
    ),
    frame: () => FrameTemplate.profile.frame!.copyWith(below: caption),
  );
}
