import 'dart:async';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/preferences.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart';
import '../../data/settings.dart';
import '../../platform/capabilities.dart';
import '../../platform/location.dart';
import '../../platform/scan_sounds.dart';
import '../../platform/system_actions.dart';
import '../settings/privacy.dart';

/// What happens after a code is taken, besides saving it.
enum AfterScan {
  /// The result shows in a card over the camera.
  showResult,

  /// The code's page opens at once, as History opens it; a code History
  /// does not keep shows in the card instead.
  openPage,

  /// A web link opens at once; the result shows as well.
  openLinks,
}

/// How long the same code is skipped once read: the gap the scanner waits
/// for, after the code left the view, before it reports it again.
const List<Duration> repeatGaps = <Duration>[
  Duration(seconds: 1),
  Duration(seconds: 3),
  Duration(seconds: 10),
  Duration(seconds: 30),
  Duration(minutes: 1),
];

/// Settings › Scanning (board ZxsSettingsMain).
@immutable
final class ScanBehaviour {
  const ScanBehaviour({
    this.sound = true,
    this.tone = ScanSound.classic,
    this.vibration = true,
    this.afterScan = AfterScan.showResult,
    this.repeatGap = const Duration(seconds: 10),
    this.copy = false,
  });

  final bool sound;

  /// The sound of a code taken, one of [ScanSound.choices]; a refused one
  /// buzzes.
  final ScanSound tone;
  final bool vibration;
  final AfterScan afterScan;

  /// One of [repeatGaps].
  final Duration repeatGap;

  /// Every code goes to the clipboard as soon as it is read.
  final bool copy;

  ScanBehaviour copyWith({
    bool? sound,
    ScanSound? tone,
    bool? vibration,
    AfterScan? afterScan,
    Duration? repeatGap,
    bool? copy,
  }) => ScanBehaviour(
    sound: sound ?? this.sound,
    tone: tone ?? this.tone,
    vibration: vibration ?? this.vibration,
    afterScan: afterScan ?? this.afterScan,
    repeatGap: repeatGap ?? this.repeatGap,
    copy: copy ?? this.copy,
  );
}

/// The scanning settings. Kept between launches.
final NotifierProvider<ScanBehaviourNotifier, ScanBehaviour>
scanBehaviourProvider = NotifierProvider<ScanBehaviourNotifier, ScanBehaviour>(
  ScanBehaviourNotifier.new,
);

/// Holds the [ScanBehaviour].
class ScanBehaviourNotifier extends StoredNotifier<ScanBehaviour> {
  ScanBehaviourNotifier() : super('scan.behaviour', const ScanBehaviour());

  @override
  ScanBehaviour decode(Object json) {
    final Map<String, Object?> map = (json as Map<Object?, Object?>)
        .cast<String, Object?>();
    const ScanBehaviour d = ScanBehaviour();
    final Duration gap = switch (map['repeatGapMs']) {
      final int ms => Duration(milliseconds: ms),
      _ => d.repeatGap,
    };
    return ScanBehaviour(
      sound: readBool(map, 'sound', d.sound),
      tone: switch (ScanSound.values.asNameMap()[map['tone']]) {
        final ScanSound t when ScanSound.choices.contains(t) => t,
        _ => d.tone,
      },
      vibration: readBool(map, 'vibration', d.vibration),
      afterScan: AfterScan.values.asNameMap()[map['afterScan']] ?? d.afterScan,
      // A gap the menu no longer offers goes back to the default.
      repeatGap: repeatGaps.contains(gap) ? gap : d.repeatGap,
      copy: readBool(map, 'copy', d.copy),
    );
  }

  @override
  Object encode(ScanBehaviour value) => <String, Object?>{
    'sound': value.sound,
    'tone': value.tone.name,
    'vibration': value.vibration,
    'afterScan': value.afterScan.name,
    'repeatGapMs': value.repeatGap.inMilliseconds,
    'copy': value.copy,
  };

  /// Changes the settings with [change].
  void update(ScanBehaviour Function(ScanBehaviour) change) =>
      save(change(state));
}

/// [template] with the feedback of the settings, the app's own rather
/// than the scanner's: the chosen [ScanBehaviour.tone] for a code taken,
/// a buzz for one refused or flagged, and on phones and tablets a haptic.
ScannerTemplate withFeedback(
  ScannerTemplate template,
  ScanBehaviour behaviour,
  Capabilities capabilities,
  SystemActions system,
) {
  final bool haptics = capabilities.canVibrate && behaviour.vibration;
  return template.copyWith(
    haptics: false,
    sound: false,
    onFeedback: () => (ScanFeedback kind) {
      final bool good =
          kind == ScanFeedback.found || kind == ScanFeedback.accepted;
      if (behaviour.sound) {
        system.scanSound(good ? behaviour.tone : ScanSound.buzz);
      }
      if (haptics) {
        unawaited(switch (kind) {
          ScanFeedback.found ||
          ScanFeedback.accepted => HapticFeedback.mediumImpact(),
          ScanFeedback.warned => HapticFeedback.heavyImpact(),
          ScanFeedback.rejected => HapticFeedback.vibrate(),
        });
      }
    },
  );
}

/// What the app does with each code a scanner takes one at a time: saves
/// it to History, and as the settings say copies it and opens its link.
class ScanActions {
  ScanActions(this._ref);

  final Ref _ref;

  /// Handles [barcode], read from [origin]. [cutOut] gives the camera's
  /// cut-out of the code, kept as its picture where it is needed.
  ///
  /// [onPlaceOff] hears that Save the place went off because the location
  /// is no longer allowed, to say so. [onSaved] hears the id of the
  /// History entry as soon as it is saved, before its place is found.
  Future<void> taken(
    Barcode barcode,
    CodeOrigin origin, {
    Future<ui.Image?> Function()? cutOut,
    PlaceOff? onPlaceOff,
    ValueChanged<String>? onSaved,
  }) async {
    final ScanBehaviour behaviour = _ref.read(scanBehaviourProvider);
    final SystemActions system = _ref.read(systemActionsProvider);
    final NewCode? entry = scannedCode(barcode, origin);
    // A code History does not keep is not copied or opened by itself
    // either: it may hold a secret.
    if (entry == null || entry.payload.isEmpty) {
      if (entry != null) {
        await _save(entry, onPlaceOff, onSaved);
      }
      return;
    }
    if (behaviour.copy) {
      unawaited(system.copy(barcode.text));
    }
    if (behaviour.afterScan == AfterScan.openLinks) {
      if (barcode.content case UrlContent(:final Uri url)
          when url.isScheme('http') || url.isScheme('https')) {
        unawaited(system.openLink(url));
      }
    }
    final Uint8List? picture = _ref.read(picturesProvider)
        ? await pictureOf(barcode, cutOut: cutOut)
        : null;
    await _save(
      scannedCode(barcode, origin, picture: picture) ?? entry,
      onPlaceOff,
      onSaved,
    );
  }

  /// Puts [entry] into History, and its place once known when Save the
  /// place is on: the code is not held back while the place is found.
  Future<void> _save(
    NewCode entry,
    PlaceOff? onPlaceOff,
    ValueChanged<String>? onSaved,
  ) async {
    final CodeRow row = await _ref.read(historyProvider).add(entry);
    onSaved?.call(row.id);
    await place(<String>[row.id], onPlaceOff: onPlaceOff);
  }

  /// Gives the codes [ids], just saved, the place of the device when Save
  /// the place is on; codes the place does not come for in time keep none.
  /// The location is never asked for here: when it is no longer allowed,
  /// Save the place goes off and [onPlaceOff] hears why.
  Future<void> place(List<String> ids, {PlaceOff? onPlaceOff}) async {
    if (ids.isEmpty || !_ref.read(placeProvider)) {
      return;
    }
    final Location location = _ref.read(locationProvider);
    final LocationAccess access = await location.access();
    if (access == LocationAccess.denied ||
        access == LocationAccess.deniedForever) {
      _ref.read(privacyProvider.notifier).setPlace(false);
      onPlaceOff?.call(access);
      return;
    }
    if (access != LocationAccess.allowed) {
      return;
    }
    final Place? place = await location.current();
    if (place == null) {
      return;
    }
    final HistoryRepository history = _ref.read(historyProvider);
    for (final String id in ids) {
      await history.edit(
        id,
        latitude: Value<double?>(place.latitude),
        longitude: Value<double?>(place.longitude),
      );
    }
  }
}

/// Hears that Save the place went off after a scan, and why.
typedef PlaceOff = void Function(LocationAccess why);

/// The app's [ScanActions].
final Provider<ScanActions> scanActionsProvider = Provider<ScanActions>(
  ScanActions.new,
);
