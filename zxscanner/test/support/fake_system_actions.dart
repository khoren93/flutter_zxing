import 'package:zxscanner/platform/system_actions.dart';

/// [SystemActions] that only record what was asked.
class FakeSystemActions implements SystemActions {
  /// The texts put on the clipboard.
  final List<String> copied = <String>[];

  /// The links opened.
  final List<Uri> opened = <Uri>[];

  /// The texts shared.
  final List<String> shared = <String>[];

  /// The sounds played: `true` for a code taken.
  final List<bool> sounds = <bool>[];

  @override
  Future<void> copy(String text) async => copied.add(text);

  @override
  Future<void> openLink(Uri url) async => opened.add(url);

  @override
  Future<void> share(String text) async => shared.add(text);

  @override
  void scanSound({required bool good}) => sounds.add(good);
}
