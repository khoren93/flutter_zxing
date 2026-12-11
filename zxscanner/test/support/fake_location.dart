import 'package:zxscanner/platform/location.dart';

/// A [Location] that is always at [place] and counts the questions.
class FakeLocation implements Location {
  FakeLocation([this.place]);

  /// Where the device is; `null` when not known.
  Place? place;

  /// How many times the place was asked.
  int asked = 0;

  @override
  Future<Place?> current() async {
    asked++;
    return place;
  }
}
