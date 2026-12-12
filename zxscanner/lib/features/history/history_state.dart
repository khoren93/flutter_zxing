import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/db/tables.dart';
import '../../data/history.dart';
import '../../data/providers.dart';

/// The time filter of History: [range] is the days the user picked.
enum HistoryWhen { any, today, week, month, range }

/// Where the codes shown came from.
enum HistorySource {
  any(null),
  camera(<CodeOrigin>{CodeOrigin.camera}),
  file(<CodeOrigin>{
    CodeOrigin.image,
    CodeOrigin.pdf,
    CodeOrigin.screen,
    CodeOrigin.shared,
    CodeOrigin.imported,
  }),
  created(<CodeOrigin>{CodeOrigin.created});

  const HistorySource(this.origins);

  /// The origins it lets through; `null` for every one.
  final Set<CodeOrigin>? origins;
}

/// What History shows: the search, the chips and the filters.
@immutable
final class HistoryQuery {
  const HistoryQuery({
    this.text = '',
    this.kinds = const <String>{},
    this.source = HistorySource.any,
    this.when = HistoryWhen.any,
    this.range,
    this.folderId,
    this.tagId,
    this.favouritesOnly = false,
    this.withNote = false,
  });

  /// The words searched for.
  final String text;

  /// Only these kinds; every kind when empty.
  final Set<String> kinds;
  final HistorySource source;
  final HistoryWhen when;

  /// The days picked for [HistoryWhen.range], first and last included, in
  /// local time.
  final DateTimeRange? range;
  final String? folderId;
  final String? tagId;
  final bool favouritesOnly;
  final bool withNote;

  /// Whether a search is typed.
  bool get searching => text.trim().isNotEmpty;

  /// How many filters are on, the search aside: the badge of the filters
  /// button.
  int get filterCount =>
      (kinds.isEmpty ? 0 : 1) +
      (source == HistorySource.any ? 0 : 1) +
      (when == HistoryWhen.any ? 0 : 1) +
      (folderId == null ? 0 : 1) +
      (tagId == null ? 0 : 1) +
      (favouritesOnly ? 1 : 0) +
      (withNote ? 1 : 0);

  /// Whether anything at all narrows the list.
  bool get narrowed => searching || filterCount > 0;

  /// The repository's filter, with times counted from [now] in local time.
  /// With nothing narrowing History a saved batch is one entry (boards
  /// ZxsHistoryList, ZxsHistoryDesktop); a search or a filter lists the
  /// codes it finds in batches one by one, as any other (ZxsHistorySearch).
  HistoryFilter filter(DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTimeRange? days = when == HistoryWhen.range ? range : null;
    return HistoryFilter(
      query: text,
      kinds: kinds.isEmpty ? null : kinds,
      origins: source.origins,
      since: switch (when) {
        HistoryWhen.any => null,
        HistoryWhen.today => today,
        HistoryWhen.week => today.subtract(const Duration(days: 6)),
        HistoryWhen.month => today.subtract(const Duration(days: 29)),
        HistoryWhen.range => days == null ? null : dayOf(days.start),
      },
      // The day after the last one, at midnight: the calendar's day, a
      // change of clocks included.
      before: days == null
          ? null
          : DateTime(days.end.year, days.end.month, days.end.day + 1),
      folderId: folderId,
      tagId: tagId,
      favouritesOnly: favouritesOnly,
      withNote: withNote,
      batches: !narrowed,
    );
  }

  HistoryQuery copyWith({
    String? text,
    Set<String>? kinds,
    HistorySource? source,
    HistoryWhen? when,
    ValueGetter<DateTimeRange?>? range,
    ValueGetter<String?>? folderId,
    ValueGetter<String?>? tagId,
    bool? favouritesOnly,
    bool? withNote,
  }) => HistoryQuery(
    text: text ?? this.text,
    kinds: kinds ?? this.kinds,
    source: source ?? this.source,
    when: when ?? this.when,
    range: range == null ? this.range : range(),
    folderId: folderId == null ? this.folderId : folderId(),
    tagId: tagId == null ? this.tagId : tagId(),
    favouritesOnly: favouritesOnly ?? this.favouritesOnly,
    withNote: withNote ?? this.withNote,
  );

  /// [kinds] with [kind] turned on or off.
  HistoryQuery toggleKind(String kind) => copyWith(
    kinds: kinds.contains(kind)
        ? (Set<String>.of(kinds)..remove(kind))
        : <String>{...kinds, kind},
  );

  @override
  bool operator ==(Object other) =>
      other is HistoryQuery &&
      other.text == text &&
      setEquals(other.kinds, kinds) &&
      other.source == source &&
      other.when == when &&
      other.range == range &&
      other.folderId == folderId &&
      other.tagId == tagId &&
      other.favouritesOnly == favouritesOnly &&
      other.withNote == withNote;

  @override
  int get hashCode => Object.hash(
    text,
    Object.hashAllUnordered(kinds),
    source,
    when,
    range,
    folderId,
    tagId,
    favouritesOnly,
    withNote,
  );
}

/// What History shows. Kept while the app runs, so the side bar's folders
/// and the page agree.
final NotifierProvider<HistoryQueryNotifier, HistoryQuery>
historyQueryProvider = NotifierProvider<HistoryQueryNotifier, HistoryQuery>(
  HistoryQueryNotifier.new,
);

/// Holds the [HistoryQuery].
class HistoryQueryNotifier extends Notifier<HistoryQuery> {
  @override
  HistoryQuery build() => const HistoryQuery();

  /// Shows what [query] lets through.
  void set(HistoryQuery query) => state = query;

  /// Changes the query with [change].
  void update(HistoryQuery Function(HistoryQuery query) change) =>
      state = change(state);

  /// Shows every code.
  void clear() => state = const HistoryQuery();
}

// ---------------------------------------------------------------------------
// Kinds and formats.

/// The kinds the filters offer first; the rest come under "More kinds".
const List<String> mainKinds = <String>[
  'url',
  'wifi',
  'contact',
  'product',
  'payment',
  'text',
  'event',
];

/// Every other kind History keeps.
const List<String> moreKinds = <String>[
  'email',
  'phone',
  'sms',
  'geo',
  'otp',
  'esim',
  'crypto',
  'wifiDpp',
  'smartHome',
  'boardingPass',
  'driverLicense',
  'vin',
  'gs1',
  'binary',
];

/// The name of [kind] (as `contentKind` writes it) in the app's language,
/// as the scanner names it: "Link", "Wi‑Fi".
String kindLabel(BuildContext context, String kind) {
  final ScannerLocalizations s = ScannerLocalizations.of(context);
  return switch (kind) {
    'url' => s.link,
    'wifi' => s.wifi,
    'contact' => s.contact,
    'event' => s.event,
    'email' => s.email,
    'phone' => s.phone,
    'sms' => s.sms,
    'geo' => s.location,
    'payment' => s.payment,
    'otp' => s.otp,
    'esim' => s.esim,
    'crypto' => s.crypto,
    'wifiDpp' => s.wifiDevice,
    'smartHome' => s.smartHome,
    'boardingPass' => s.boardingPass,
    'driverLicense' => s.driverLicense,
    'vin' => s.vehicle,
    'product' => s.product,
    'gs1' => s.gs1,
    'binary' => s.binary,
    _ => s.text,
  };
}

/// The format by its library name, `null` for one this version lacks.
BarcodeFormat? formatOf(String name) => BarcodeFormat.values.asNameMap()[name];

/// The name a person reads for the format [name]: "QR Code", "EAN-13".
String formatLabel(String name) => formatOf(name)?.displayName ?? name;

/// Where [origin] is in words.
String originLabel(AppLocalizations l10n, CodeOrigin origin) =>
    switch (origin) {
      CodeOrigin.camera => l10n.historyOriginCamera,
      CodeOrigin.image => l10n.historyOriginImage,
      CodeOrigin.pdf => l10n.historyOriginPdf,
      CodeOrigin.screen => l10n.historyOriginScreen,
      CodeOrigin.shared => l10n.historyOriginShared,
      CodeOrigin.created => l10n.historyOriginCreated,
      CodeOrigin.imported => l10n.historyOriginImported,
    };

/// The time filter of [query] in words: "Last 7 days", "1 – 7 Dec";
/// `null` for any time.
String? whenLabel(BuildContext context, HistoryQuery query) {
  final AppLocalizations l10n = context.l10n;
  return switch (query.when) {
    HistoryWhen.any => null,
    HistoryWhen.today => l10n.historyToday,
    HistoryWhen.week => l10n.historyLast7Days,
    HistoryWhen.month => l10n.historyLast30Days,
    HistoryWhen.range => switch (query.range) {
      final DateTimeRange r => rangeLabel(context, r, DateTime.now()),
      null => l10n.historyPickDates,
    },
  };
}

/// The days of [range] in a few characters: "7 Dec", "1 Dec – 7 Dec",
/// with the years when they are not this one.
String rangeLabel(BuildContext context, DateTimeRange range, DateTime now) {
  final String locale = Localizations.localeOf(context).toLanguageTag();
  final DateTime start = dayOf(range.start);
  final DateTime end = dayOf(range.end);
  final DateFormat format = start.year == now.year && end.year == now.year
      ? DateFormat.MMMd(locale)
      : DateFormat.yMMMd(locale);
  return start == end
      ? format.format(start)
      : '${format.format(start)} – ${format.format(end)}';
}

// ---------------------------------------------------------------------------
// Days and times.

/// The local day of [time], at midnight.
DateTime dayOf(DateTime time) {
  final DateTime t = time.toLocal();
  return DateTime(t.year, t.month, t.day);
}

/// The heading of the day [day]: Today, Yesterday, "Monday, 7 December",
/// with the year when it is not this one.
String dayLabel(BuildContext context, DateTime day, DateTime now) {
  final AppLocalizations l10n = context.l10n;
  final DateTime today = dayOf(now);
  final int ago = today.difference(day).inDays;
  if (ago == 0) {
    return l10n.historyToday;
  }
  if (ago == 1) {
    return l10n.historyYesterday;
  }
  final String locale = Localizations.localeOf(context).toLanguageTag();
  return day.year == today.year
      ? DateFormat.MMMMEEEEd(locale).format(day)
      : DateFormat.yMMMMEEEEd(locale).format(day);
}

/// When [time] was in a few characters: the time today, Yesterday, a
/// weekday in the last week, otherwise the date.
String shortWhen(BuildContext context, DateTime time, DateTime now) {
  final String locale = Localizations.localeOf(context).toLanguageTag();
  final DateTime local = time.toLocal();
  final DateTime day = dayOf(local);
  final int ago = dayOf(now).difference(day).inDays;
  if (ago == 0) {
    return timeOfDay(context, local);
  }
  if (ago == 1) {
    return context.l10n.historyYesterday;
  }
  if (ago < 7) {
    return DateFormat.E(locale).format(local);
  }
  return day.year == now.year
      ? DateFormat.MMMd(locale).format(local)
      : DateFormat.yMMMd(locale).format(local);
}

/// The time of day of [time] as the system writes it: 14:22, 2:22 PM.
String timeOfDay(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// [dateTimeStamp] with what it needs of [context] read now, for a name
/// made later.
String Function(DateTime time) dateTimeStamper(BuildContext context) {
  final MaterialLocalizations dates = MaterialLocalizations.of(context);
  final bool h24 = MediaQuery.alwaysUse24HourFormatOf(context);
  return (DateTime time) {
    final DateTime local = time.toLocal();
    return '${dates.formatMediumDate(local)}, '
        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: h24)}';
  };
}

/// The date and time of [time] as the system writes them, "Sat, Dec 12,
/// 2:22 PM": the name of a batch or of an import's folder.
String dateTimeStamp(BuildContext context, DateTime time) =>
    dateTimeStamper(context)(time);

/// When [time] was in full: "Today, 14:22".
String fullWhen(BuildContext context, DateTime time, DateTime now) =>
    context.l10n.historyDayTime(
      dayLabel(context, dayOf(time), now),
      timeOfDay(context, time),
    );

// ---------------------------------------------------------------------------
// Folders and tags.

/// The folders in their order, with their numbers of codes.
final StreamProvider<List<FolderCount>> folderCountsProvider =
    StreamProvider.autoDispose<List<FolderCount>>(
      (Ref ref) => ref.watch(historyProvider).watchFolderCounts(),
    );

/// The tags by name, with their numbers of codes.
final StreamProvider<List<TagCount>> tagCountsProvider =
    StreamProvider.autoDispose<List<TagCount>>(
      (Ref ref) => ref.watch(historyProvider).watchTagCounts(),
    );
