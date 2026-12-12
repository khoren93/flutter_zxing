import 'package:flutter_zxing/scanner.dart' show LinkService, LinkServiceInput;

import 'code_design.dart';
import 'create_draft.dart';
import 'create_fields.dart';
import 'create_kinds.dart';
import 'phone_input.dart';

/// Longest text a card's caption gets from the form.
const int _longest = 48;

/// The text a card puts under a code of [draft] when the user has written
/// none: what the code is, as people read it. A messenger's handle with
/// `@` in capitals ("@DUROV"), the number of a WhatsApp chat, the network of a Wi-Fi
/// code, the host of a website, the name on a contact. `null` when the
/// form gives nothing to say.
String? suggestedCaption(CreateDraft draft) {
  String? v(String id) {
    final String s = draft.value(id).trim();
    return s.isEmpty ? null : s;
  }

  final String? text = switch (draft.kind) {
    CreateKind.link =>
      draft.value('linkTo') == 'service'
          ? _serviceCaption(serviceOf(draft.values), v('value'))
          : _hostOf(v('url')),
    CreateKind.wifi => v('ssid'),
    CreateKind.contact => v('name') ?? v('organization'),
    CreateKind.email => v('address'),
    CreateKind.phone || CreateKind.sms => switch (v('number')) {
      final String n => phoneDisplay(
        n,
        phoneCountry(draft.value(phoneCountryKey('number'))),
      ),
      null => null,
    },
    CreateKind.event => v('summary'),
    CreateKind.geo => v('query'),
    CreateKind.sepa ||
    CreateKind.swiss ||
    CreateKind.upi ||
    CreateKind.pix => v('name'),
    _ => null,
  };
  if (text == null) {
    return null;
  }
  // One line: the first of a longer text, cut at a word.
  final String line = text.split(RegExp(r'[\r\n]+')).first.trim();
  if (line.length <= _longest) {
    return line;
  }
  final int space = line.lastIndexOf(' ', _longest);
  return '${line.substring(0, space > _longest ~/ 2 ? space : _longest).trim()}…';
}

/// The handle, number or name [value] is on [service]: `@name` for a
/// user name, also when [value] is a whole link to the profile.
String? _serviceCaption(LinkService service, String? value) {
  if (value == null) {
    return null;
  }
  switch (service.input) {
    case LinkServiceInput.phone:
      return value;
    case LinkServiceInput.query:
      return value;
    case LinkServiceInput.id:
      final Uri? uri = Uri.tryParse(value);
      return uri != null && uri.hasScheme ? _hostOf(value) : value;
    case LinkServiceInput.username:
      String name = value;
      final Uri? uri = Uri.tryParse(value);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        final List<String> path = <String>[
          for (final String s in uri.pathSegments)
            if (s.isNotEmpty) s,
        ];
        // linkedin.com/in/name, snapchat.com/add/name, reddit.com/user/name.
        while (path.length > 1 &&
            const <String>{'in', 'add', 'user', 'u'}.contains(path.first)) {
          path.removeAt(0);
        }
        if (path.isEmpty) {
          return _hostOf(value);
        }
        if (service == LinkService.reddit &&
            path.length > 1 &&
            path[0] == 'r') {
          return 'r/${path[1]}';
        }
        name = path.first;
      }
      if (service == LinkService.reddit && RegExp('^r/').hasMatch(name)) {
        return name;
      }
      name = name.replaceFirst(RegExp('^(u|user)/'), '');
      name = name.startsWith('@') ? name.substring(1) : name;
      name = name.replaceFirst(RegExp(r'/+$'), '');
      // In capitals, as messengers print it on their profile codes; the
      // link keeps the name as the service writes it.
      return name.isEmpty ? null : '@${name.toUpperCase()}';
  }
}

/// The host of a link, without `www.`: `flutter.dev`; the path too when it
/// is short (`discord.gg/flutter`).
String? _hostOf(String? url) {
  if (url == null) {
    return null;
  }
  final Uri? uri = Uri.tryParse(url.contains('://') ? url : 'https://$url');
  final String host = (uri?.host ?? '').replaceFirst(RegExp(r'^www\.'), '');
  if (host.isEmpty) {
    return url;
  }
  final String path = uri!.path.replaceFirst(RegExp(r'/+$'), '');
  return path.isNotEmpty &&
          path.length <= 24 &&
          !path.substring(1).contains('/')
      ? '$host$path'
      : host;
}

/// [design] with its caption following the form: when the text under the
/// code is still what the form gave before ([before]) or a card's sample
/// ([samples]), it becomes what the form gives now ([now]), or [fallback]
/// when the form gives nothing; text the user wrote stays.
CodeDesign followCaption(
  CodeDesign design, {
  required String? before,
  required String? now,
  Set<String> samples = const <String>{},
  String fallback = '',
}) {
  final FrameDesign? frame = design.frame;
  if (frame == null) {
    return design;
  }
  final String below = frame.below.trim();
  final bool ours =
      below.isNotEmpty &&
      ((before != null && below == before) || samples.contains(below));
  final String next = now ?? (samples.contains(below) ? below : fallback);
  if (!ours || next == frame.below) {
    return design;
  }
  return design.copyWith(frame: () => frame.copyWith(below: next));
}
