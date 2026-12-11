import 'package:zxscanner/platform/location.dart';

/// A [Location] that is always at [place], allowed as [allowed] says, and
/// counts the questions.
class FakeLocation implements Location {
  FakeLocation([this.place]);

  /// Where the device is; `null` when not known.
  Place? place;

  /// Whether the app may know the place now.
  LocationAccess allowed = LocationAccess.allowed;

  /// What the user answers when asked; [allowed] becomes it.
  LocationAccess answer = LocationAccess.allowed;

  /// How long the place takes to come.
  Duration delay = Duration.zero;

  @override
  bool canOpenSettings = true;

  /// How many times the place was asked.
  int asked = 0;

  /// How many times the user was asked to allow the location.
  int questions = 0;

  /// The settings opened, by why.
  final List<LocationAccess> settingsOpened = <LocationAccess>[];

  @override
  Future<LocationAccess> access() async => allowed;

  @override
  Future<LocationAccess> ask() async {
    questions++;
    return allowed = answer;
  }

  @override
  Future<Place?> current() async {
    asked++;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    return place;
  }

  @override
  Future<void> openSettings(LocationAccess why) async =>
      settingsOpened.add(why);
}
