import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../history/history_sheets.dart';
import 'code_table.dart';
import 'tables.dart';

/// Asks which columns of another app's table hold the code's text, format,
/// date and note; `null` when the user closes the sheet.
Future<ColumnMatch?> showColumnsSheet(
  BuildContext context,
  List<List<String>> rows,
) => showModalBottomSheet<ColumnMatch>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  // HistorySheet draws its own grab handle.
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (BuildContext context) => ColumnsSheet(rows: rows),
);

/// The column matching sheet: a dropdown for each thing a column may hold,
/// each column shown by its name and what its first row holds.
class ColumnsSheet extends StatefulWidget {
  const ColumnsSheet({required this.rows, super.key});

  final List<List<String>> rows;

  @override
  State<ColumnsSheet> createState() => _ColumnsSheetState();
}

class _ColumnsSheetState extends State<ColumnsSheet> {
  late ColumnMatch match = guessColumns(widget.rows);

  /// No column: the value of None in the dropdowns.
  static const int _none = -1;

  late final int _width = widthOf(widget.rows);

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final int count = otherCodes(widget.rows, match).length;
    return HistorySheet(
      title: l10n.transferColumnsTitle,
      bottom: ZxButton(
        label: l10n.transferImportButton(count),
        kind: ZxButtonKind.primary,
        large: true,
        expand: true,
        onPressed: count == 0 ? null : () => Navigator.of(context).pop(match),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.transferColumnsBody,
            style: zx.text.body.copyWith(color: zx.colors.inkMuted),
          ),
          const SizedBox(height: space4),
          ZxGroup(
            children: <Widget>[
              ZxRow(
                title: l10n.transferHeaderRow,
                trailing: ZxSwitch(
                  value: match.header,
                  semanticLabel: l10n.transferHeaderRow,
                  onChanged: (bool v) =>
                      setState(() => match = match.copyWith(header: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: space3),
          ZxGroup(
            children: <Widget>[
              _row(
                l10n.transferColumnText,
                match.text,
                (int c) => match.copyWith(text: c),
                optional: false,
              ),
              _row(
                l10n.transferFormat,
                match.format,
                (int c) => match.copyWith(format: () => _or(c)),
              ),
              _row(
                l10n.transferColumnDate,
                match.date,
                (int c) => match.copyWith(date: () => _or(c)),
              ),
              _row(
                l10n.transferColumnNote,
                match.note,
                (int c) => match.copyWith(note: () => _or(c)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static int? _or(int c) => c == _none ? null : c;

  Widget _row(
    String title,
    int? value,
    ColumnMatch Function(int column) change, {
    bool optional = true,
  }) {
    final AppLocalizations l10n = context.l10n;
    final List<String> first = widget.rows.first;
    final List<String>? sample = match.header
        ? (widget.rows.length > 1 ? widget.rows[1] : null)
        : first;
    String name(int i) {
      final String n = match.header && i < first.length ? first[i].trim() : '';
      return n.isEmpty ? l10n.transferColumn(columnName(i)) : n;
    }

    String? detail(int i) {
      final String v = sample != null && i < sample.length
          ? sample[i].trim()
          : '';
      if (v.isEmpty) {
        return null;
      }
      return v.length > 24 ? '${v.substring(0, 23)}…' : v;
    }

    return ZxRow(
      title: title,
      trailing: ZxDropdown<int>(
        inline: true,
        semanticLabel: title,
        value: value ?? _none,
        items: <ZxDropdownItem<int>>[
          if (optional) ZxDropdownItem<int>(_none, l10n.transferColumnNone),
          for (int i = 0; i < _width; i++)
            ZxDropdownItem<int>(i, name(i), detail: detail(i)),
        ],
        onChanged: (int c) => setState(() => match = change(c)),
      ),
    );
  }
}
