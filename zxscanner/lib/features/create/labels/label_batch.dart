import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';

import '../../../data/settings.dart';
import '../../../platform/code_maker.dart';
import '../code_design.dart';
import 'label_papers.dart';

/// Where the codes of a batch come from (board ZxsCreateMany).
enum BatchSource { numbered, list, csv }

/// The check digit added to numbered codes.
enum BatchCheckDigit {
  none(null),
  gs1(CheckDigit.gs1),
  luhn(CheckDigit.luhn);

  const BatchCheckDigit(this.digit);

  final CheckDigit? digit;
}

/// The most codes one batch makes: about 1 000 pages of small labels.
const int maxBatch = 100000;

/// What is wrong with the numbering fields.
enum NumberingProblem { pattern, start, step, count, tooMany, checkDigit }

/// Numbered codes from the fields of the form, or what is wrong with them.
({SerialItems? items, NumberingProblem? problem}) numbering({
  required String pattern,
  required String start,
  required String step,
  required String count,
  BatchCheckDigit checkDigit = BatchCheckDigit.none,
}) {
  ({SerialItems? items, NumberingProblem? problem}) fail(NumberingProblem p) =>
      (items: null, problem: p);
  final int? from = int.tryParse(start.trim());
  final int? by = int.tryParse(step.trim());
  final int? n = int.tryParse(count.trim());
  if (!RegExp(r'\{n(:\d+)?\}').hasMatch(pattern)) {
    return fail(NumberingProblem.pattern);
  }
  if (from == null || from < 0) {
    return fail(NumberingProblem.start);
  }
  if (by == null || by == 0) {
    return fail(NumberingProblem.step);
  }
  if (n == null || n < 1) {
    return fail(NumberingProblem.count);
  }
  if (n > maxBatch) {
    return fail(NumberingProblem.tooMany);
  }
  try {
    return (
      items: SerialItems(
        pattern,
        count: n,
        start: from,
        step: by,
        checkDigit: checkDigit.digit,
      ),
      problem: null,
    );
  } on ArgumentError catch (e) {
    final String what = '${e.name} ${e.message}';
    if (checkDigit.digit != null && !what.contains('count')) {
      // A pattern that is fine without the check digit has letters in it.
      try {
        SerialItems(pattern, count: n, start: from, step: by);
        return fail(NumberingProblem.checkDigit);
      } on ArgumentError {
        // Wrong in its own right: said below.
      }
    }
    if (what.contains('below 0') || what.contains('above')) {
      return fail(NumberingProblem.count);
    }
    return fail(NumberingProblem.pattern);
  } on FormatException {
    return fail(NumberingProblem.checkDigit);
  }
}

/// Codes typed or pasted one a line, and what was left out.
@immutable
final class ListBatch {
  const ListBatch({
    required this.items,
    required this.emptyLines,
    required this.repeated,
    required this.repeats,
  });

  /// One line a code, each trimmed; empty lines left out, repeats kept
  /// unless asked.
  factory ListBatch.of(String text, {bool unique = false}) {
    final BarcodeItems all = BarcodeItems.lines(text);
    final int lines = text.trim().isEmpty
        ? 0
        : text.trimRight().split(RegExp(r'\r\n|\r|\n')).length;
    final Set<String> seen = <String>{};
    String? repeated;
    int repeats = 0;
    for (final String item in all) {
      if (!seen.add(item)) {
        repeated ??= item;
        repeats++;
      }
    }
    return ListBatch(
      items: unique ? BarcodeItems.lines(text, unique: true) : all,
      emptyLines: lines - all.length,
      repeated: repeated,
      repeats: repeats,
    );
  }

  final List<String> items;

  /// Lines with nothing on them (the last empty line is not counted).
  final int emptyLines;

  /// The first code that is there more than once.
  final String? repeated;

  /// Lines that repeat a code before them.
  final int repeats;
}

/// A CSV file read for a batch: its rows and how its cells are separated.
@immutable
final class CsvBatch {
  const CsvBatch({
    required this.name,
    required this.rows,
    required this.separator,
  });

  /// Reads [text]; the separator is the one the first row has most of.
  factory CsvBatch.parse(String name, String text) {
    final String sep = csvSeparator(text);
    return CsvBatch(
      name: name,
      rows: BarcodeItems.csvRows(text, separator: sep).toList(),
      separator: sep,
    );
  }

  final String name;
  final List<List<String>> rows;
  final String separator;

  /// The most cells a row has.
  int get columns => rows.fold<int>(
    0,
    (int most, List<String> r) => r.length > most ? r.length : most,
  );

  /// The names of the columns: the first row's cells with [header], or
  /// their numbers.
  List<String> columnNames({required bool header}) => <String>[
    for (int i = 0; i < columns; i++) _columnName(i, header: header),
  ];

  String _columnName(int i, {required bool header}) {
    final String name = header && rows.isNotEmpty && i < rows.first.length
        ? rows.first[i].trim()
        : '';
    return name.isEmpty ? '${i + 1}' : name;
  }

  /// The column that most looks like codes: the first one whose name says
  /// so, else the first one of digits, else the first.
  int guessColumn({required bool header}) {
    final List<String> names = columnNames(header: header);
    final RegExp codeName = RegExp(
      'code|gtin|ean|upc|sku|isbn|barcode|id|код|артикул|կոդ',
      caseSensitive: false,
    );
    if (header) {
      for (int i = 0; i < names.length; i++) {
        if (codeName.hasMatch(names[i])) {
          return i;
        }
      }
    }
    final List<List<String>> data = header ? rows.skip(1).toList() : rows;
    if (data.isNotEmpty) {
      for (int i = 0; i < names.length; i++) {
        final String cell = i < data.first.length ? data.first[i].trim() : '';
        if (RegExp(r'^\d{6,}$').hasMatch(cell)) {
          return i;
        }
      }
    }
    return 0;
  }

  /// The codes of [column]: one a row, trimmed, empty cells left out, each
  /// with its row's number in the file (from 1).
  List<({int row, String item})> items({
    required int column,
    required bool header,
  }) => <({int row, String item})>[
    for (int i = header ? 1 : 0; i < rows.length; i++)
      if (column < rows[i].length && rows[i][column].trim().isNotEmpty)
        (row: i + 1, item: rows[i][column].trim()),
  ];
}

/// The separator of a CSV text: of `,`, `;` and tab the one its first line
/// has most of (a comma when it has none), as `BarcodeItems.csv` takes it.
String csvSeparator(String text) {
  final String body = text.startsWith('﻿') ? text.substring(1) : text;
  final int end = body.indexOf(RegExp(r'\r|\n'));
  final String first = end < 0 ? body : body.substring(0, end);
  String best = ',';
  int most = 0;
  for (final String sep in <String>[',', ';', '\t']) {
    final int n = sep.allMatches(first).length;
    if (n > most) {
      best = sep;
      most = n;
    }
  }
  return best;
}

/// The items of [items] that [writer] cannot encode, by index: the first
/// [cap] of them. Each round asks [maker] for the first problem of what is
/// left.
Future<List<BarcodeItemIssue>> itemIssues(
  CodeMaker maker,
  BarcodeWriter writer,
  List<String> items, {
  int cap = 100,
}) async {
  final List<BarcodeItemIssue> out = <BarcodeItemIssue>[];
  List<int> left = List<int>.generate(items.length, (int i) => i);
  while (out.length < cap && left.isNotEmpty) {
    final BarcodeItemIssue? issue = await maker.checkItems(writer, <String>[
      for (final int i in left) items[i],
    ]);
    if (issue == null) {
      break;
    }
    final int at = left[issue.index];
    out.add(BarcodeItemIssue(at, issue.item, issue.message));
    left = <int>[
      ...left.sublist(0, issue.index),
      ...left.sublist(issue.index + 1),
    ];
  }
  return out;
}

/// The codes a label sheet prints and how they look: what Many codes
/// hands to the label sheet.
@immutable
final class LabelBatch {
  const LabelBatch({
    required this.items,
    this.format = BarcodeFormat.qrCode,
    this.design = const CodeDesign(),
    this.caption = true,
  });

  final List<String> items;
  final BarcodeFormat format;
  final CodeDesign design;

  /// The code's text under each code.
  final bool caption;

  BarcodeWriter get writer =>
      BarcodeWriter(format, errorCorrection: design.errorCorrectionFor(format));

  /// The style on paper: the code part of the design, without its frame.
  BarcodeStyle get style => design.copyWith(frame: () => null).toStyle();

  LabelBatch copyWith({bool? caption}) => LabelBatch(
    items: items,
    format: format,
    design: design,
    caption: caption ?? this.caption,
  );
}

/// The batch the label sheet shows; Many codes sets it.
final NotifierProvider<LabelBatchNotifier, LabelBatch?> labelBatchProvider =
    NotifierProvider<LabelBatchNotifier, LabelBatch?>(LabelBatchNotifier.new);

/// Holds the [LabelBatch] of the label sheet.
class LabelBatchNotifier extends Notifier<LabelBatch?> {
  @override
  LabelBatch? build() => null;

  /// Puts [batch] on the label sheet.
  void set(LabelBatch batch) => state = batch;

  /// Shows or hides the text under each code.
  void caption({required bool on}) => state = state?.copyWith(caption: on);
}

/// The label paper chosen, the papers used lately and the user's own.
@immutable
final class PaperChoice {
  const PaperChoice({
    this.selected,
    this.recent = const <String>[],
    this.mine = const <LabelPaper>[],
  });

  /// The id of the paper picked last; `null` before the first pick.
  final String? selected;

  /// Ids of papers picked before, the latest first.
  final List<String> recent;
  final List<LabelPaper> mine;

  /// The paper picked, or the usual one where the user lives: Avery 5160
  /// on US Letter, Avery L7160 on A4.
  LabelPaper paper({required bool letter}) =>
      paperById(selected, mine: mine) ??
      paperById(letter ? 'averyUs-5160' : 'avery-l7160')!;
}

/// How many papers "Used before" keeps.
const int recentPapers = 3;

/// The label paper of this device; kept between launches.
final NotifierProvider<PaperChoiceNotifier, PaperChoice> paperChoiceProvider =
    NotifierProvider<PaperChoiceNotifier, PaperChoice>(PaperChoiceNotifier.new);

/// Holds the [PaperChoice].
class PaperChoiceNotifier extends StoredNotifier<PaperChoice> {
  PaperChoiceNotifier() : super('labelPaper', const PaperChoice());

  @override
  PaperChoice decode(Object json) {
    final Map<String, Object?> map = json as Map<String, Object?>;
    return PaperChoice(
      selected: map['selected'] as String?,
      recent: <String>[
        for (final Object? id in map['recent'] as List<Object?>? ?? <Object?>[])
          if (id is String) id,
      ],
      mine: <LabelPaper>[
        for (final Object? p in map['mine'] as List<Object?>? ?? <Object?>[])
          ?LabelPaper.fromJson(p),
      ],
    );
  }

  @override
  Object encode(PaperChoice value) => <String, Object?>{
    'selected': ?value.selected,
    'recent': value.recent,
    'mine': <Object?>[for (final LabelPaper p in value.mine) p.toJson()],
  };

  /// Picks [paper] and puts it first in "Used before".
  void pick(LabelPaper paper) => save(
    PaperChoice(
      selected: paper.id,
      recent: <String>[
        paper.id,
        ...state.recent.where((String id) => id != paper.id),
      ].take(recentPapers).toList(),
      mine: state.mine,
    ),
  );

  /// Keeps the user's own [paper] (replacing one of its id) and picks it.
  void addMine(LabelPaper paper) {
    save(
      PaperChoice(
        selected: state.selected,
        recent: state.recent,
        mine: <LabelPaper>[
          ...state.mine.where((LabelPaper p) => p.id != paper.id),
          paper,
        ],
      ),
    );
    pick(paper);
  }
}
