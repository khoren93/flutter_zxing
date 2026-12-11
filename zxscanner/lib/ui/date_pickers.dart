import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The system's date and time pickers in the app's colours and shapes:
/// the raised surface, the app's primary fill for the chosen day, soft
/// mint for a range. They open over everything, sheets included.
ThemeData pickerTheme(BuildContext context) {
  final ThemeData theme = Theme.of(context);
  final ZxTheme zx = ZxTheme.of(context);
  final ZxColors c = zx.colors;
  final RoundedRectangleBorder shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radiusXl),
  );
  final ButtonStyle button = TextButton.styleFrom(
    foregroundColor: c.lockInk,
    textStyle: zx.text.bodyStrong,
  );
  return theme.copyWith(
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.raised,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      headerBackgroundColor: c.raised,
      headerForegroundColor: c.ink,
      dividerColor: c.line,
      todayBorder: BorderSide(color: c.lockInk),
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? c.onPrimaryFill : c.lockInk,
      ),
      rangePickerBackgroundColor: c.surface,
      rangePickerSurfaceTintColor: Colors.transparent,
      rangePickerShape: shape,
      rangePickerHeaderBackgroundColor: c.surface,
      rangePickerHeaderForegroundColor: c.ink,
      rangeSelectionBackgroundColor: c.lockSoft,
      cancelButtonStyle: button,
      confirmButtonStyle: button,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: c.raised,
      shape: shape,
      dialBackgroundColor: c.surface,
      hourMinuteColor: WidgetStateColor.resolveWith(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.selected) ? c.lockSoft : c.surface,
      ),
      hourMinuteTextColor: c.ink,
      dialHandColor: c.primaryFill,
      entryModeIconColor: c.inkMuted,
      cancelButtonStyle: button,
      confirmButtonStyle: button,
    ),
  );
}

Widget _themed(BuildContext context, Widget? child) =>
    Theme(data: pickerTheme(context), child: child!);

/// The first day the pickers offer.
final DateTime pickerFirstDay = DateTime(1900);

/// The last day the pickers offer.
final DateTime pickerLastDay = DateTime(2100, 12, 31);

/// Asks for a first and a last day, up to [last]; `null` when cancelled.
Future<DateTimeRange?> pickDateRange(
  BuildContext context, {
  DateTimeRange? initial,
  DateTime? last,
}) {
  final DateTime end = last ?? pickerLastDay;
  DateTimeRange? start = initial;
  if (start != null && (start.end.isAfter(end) || start.start.isAfter(end))) {
    start = null;
  }
  return showDateRangePicker(
    context: context,
    initialDateRange: start,
    firstDate: DateTime(2000),
    lastDate: end,
    builder: _themed,
  );
}

/// Asks for a day; `null` when cancelled.
Future<DateTime?> pickDate(BuildContext context, {DateTime? initial}) =>
    showDatePicker(
      context: context,
      initialDate: _within(initial ?? DateTime.now()),
      firstDate: pickerFirstDay,
      lastDate: pickerLastDay,
      builder: _themed,
    );

/// Asks for a day, then a time of it; `null` when either is cancelled.
Future<DateTime?> pickDateTime(
  BuildContext context, {
  DateTime? initial,
}) async {
  final DateTime from = _within(initial ?? DateTime.now());
  final DateTime? day = await pickDate(context, initial: from);
  if (day == null || !context.mounted) {
    return null;
  }
  final TimeOfDay? time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(from),
    builder: _themed,
  );
  if (time == null) {
    return null;
  }
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
}

DateTime _within(DateTime t) => t.isBefore(pickerFirstDay)
    ? pickerFirstDay
    : t.isAfter(pickerLastDay)
    ? pickerLastDay
    : t;
