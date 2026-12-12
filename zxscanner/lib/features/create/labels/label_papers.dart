import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart' show EdgeInsets;

/// Who makes a sheet of labels: the filters of the paper catalogue.
enum PaperMaker {
  avery('Avery'),
  zweckform('Avery Zweckform'),
  herma('Herma'),
  averyUs('Avery'),

  /// Paper the user measured and saved.
  mine('');

  const PaperMaker(this.brand);

  /// The name printed on the box.
  final String brand;
}

/// Millimetres in [inches].
double inch(double inches) => inches * 25.4;

/// A sheet of labels: its page, the grid and where the labels sit, all in
/// millimetres. The catalogue holds the products sold in shops; the user
/// may add their own.
@immutable
final class LabelPaper {
  const LabelPaper({
    required this.id,
    required this.maker,
    required this.code,
    required this.paper,
    required this.columns,
    required this.rows,
    required this.labelWidth,
    required this.labelHeight,
    required this.left,
    required this.top,
    this.columnGap = 0,
    this.rowGap = 0,
    this.also = const <String>[],
  });

  /// A sheet whose labels sit in the middle of the page, as most do: the
  /// margins are what the labels and gaps leave.
  factory LabelPaper.centred({
    required String id,
    required PaperMaker maker,
    required String code,
    required PaperSize paper,
    required int columns,
    required int rows,
    required double labelWidth,
    required double labelHeight,
    double columnGap = 0,
    double rowGap = 0,
    List<String> also = const <String>[],
  }) {
    final double across = columns * labelWidth + (columns - 1) * columnGap;
    final double down = rows * labelHeight + (rows - 1) * rowGap;
    return LabelPaper(
      id: id,
      maker: maker,
      code: code,
      paper: paper,
      columns: columns,
      rows: rows,
      labelWidth: labelWidth,
      labelHeight: labelHeight,
      left: _round((paper.width - across) / 2),
      top: _round((paper.height - down) / 2),
      columnGap: columnGap,
      rowGap: rowGap,
      also: also,
    );
  }

  /// Reads paper the user saved; `null` for something else.
  static LabelPaper? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    double? n(String key) => switch (json[key]) {
      final num v => v.toDouble(),
      _ => null,
    };
    final Object? id = json['id'];
    final Object? name = json['name'];
    final double? pw = n('paperWidth');
    final double? ph = n('paperHeight');
    final Object? columns = json['columns'];
    final Object? rows = json['rows'];
    final double? w = n('labelWidth');
    final double? h = n('labelHeight');
    if (id is! String ||
        name is! String ||
        pw == null ||
        ph == null ||
        columns is! int ||
        rows is! int ||
        w == null ||
        h == null) {
      return null;
    }
    return LabelPaper(
      id: id,
      maker: PaperMaker.mine,
      code: name,
      paper: PaperSize(pw, ph),
      columns: columns,
      rows: rows,
      labelWidth: w,
      labelHeight: h,
      left: n('left') ?? 0,
      top: n('top') ?? 0,
      columnGap: n('columnGap') ?? 0,
      rowGap: n('rowGap') ?? 0,
    );
  }

  /// Stable across versions: kept in the settings for "Used before".
  final String id;
  final PaperMaker maker;

  /// The product number on the box, or the name of the user's paper.
  final String code;

  /// Other numbers of the same layout, such as J8160 for L7160.
  final List<String> also;
  final PaperSize paper;
  final int columns;
  final int rows;
  final double labelWidth;
  final double labelHeight;

  /// From the left edge of the page to the first column.
  final double left;

  /// From the top edge of the page to the first row.
  final double top;
  final double columnGap;
  final double rowGap;

  /// "Avery L7160", or the user's own name.
  String get name => maker == PaperMaker.mine ? code : '${maker.brand} $code';

  int get labelsPerSheet => columns * rows;

  /// The width the labels and the gaps between them take.
  double get labelsWidth => columns * labelWidth + (columns - 1) * columnGap;

  /// The height the labels and the gaps between them take.
  double get labelsHeight => rows * labelHeight + (rows - 1) * rowGap;

  /// From the last column to the right edge of the page.
  double get right => paper.width - left - labelsWidth;

  /// From the last row to the bottom edge of the page.
  double get bottom => paper.height - top - labelsHeight;

  /// Whether the labels are on the page: no margin below zero (a tenth of a
  /// millimetre is let pass for rounding).
  bool get fits =>
      columns > 0 &&
      rows > 0 &&
      labelWidth > 0 &&
      labelHeight > 0 &&
      left >= -0.1 &&
      top >= -0.1 &&
      right >= -0.1 &&
      bottom >= -0.1 &&
      columnGap >= 0 &&
      rowGap >= 0;

  /// The page margins for [BarcodeLabelSheet]: with them its label size is
  /// this paper's.
  EdgeInsets get margin => EdgeInsets.fromLTRB(
    math.max(0, left),
    math.max(0, top),
    math.max(0, right),
    math.max(0, bottom),
  );

  /// The layout of a sheet of codes on this paper; [startAt] is the label
  /// the first code goes on, from 1 (see [BarcodeLabelSheet.startAt]).
  BarcodeLabelSheet sheet({
    BarcodeWriter writer = const BarcodeWriter(BarcodeFormat.qrCode),
    BarcodeStyle style = BarcodeStyle.classic,
    bool caption = true,
    double? codeSize,
    LabelOrder order = LabelOrder.rows,
    int startAt = 1,
  }) => BarcodeLabelSheet(
    paper: paper,
    columns: columns,
    rows: rows,
    margin: margin,
    columnGap: columnGap,
    rowGap: rowGap,
    // Small labels keep more room for the code.
    padding: math.min(2, math.min(labelWidth, labelHeight) / 10),
    caption: caption,
    captionSize: math.min(3, labelHeight / 5),
    codeSize: codeSize,
    writer: writer,
    style: style,
    order: order,
    startAt: startAt,
  );

  /// Whether [query] names this paper: its number, another number of the
  /// same layout or the maker, ignoring case, spaces and dashes.
  bool matches(String query) {
    final String q = _plain(query);
    if (q.isEmpty) {
      return true;
    }
    return <String>[
      code,
      ...also,
      name,
      maker.brand,
    ].any((String s) => _plain(s).contains(q));
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': code,
    'paperWidth': paper.width,
    'paperHeight': paper.height,
    'columns': columns,
    'rows': rows,
    'labelWidth': labelWidth,
    'labelHeight': labelHeight,
    'left': left,
    'top': top,
    'columnGap': columnGap,
    'rowGap': rowGap,
  };

  @override
  bool operator ==(Object other) =>
      other is LabelPaper &&
      other.id == id &&
      other.code == code &&
      other.paper == paper &&
      other.columns == columns &&
      other.rows == rows &&
      other.labelWidth == labelWidth &&
      other.labelHeight == labelHeight &&
      other.left == left &&
      other.top == top &&
      other.columnGap == columnGap &&
      other.rowGap == rowGap;

  @override
  int get hashCode => Object.hash(
    id,
    code,
    paper,
    columns,
    rows,
    labelWidth,
    labelHeight,
    left,
    top,
    columnGap,
    rowGap,
  );

  static String _plain(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s\-_.]'), '');

  static double _round(double mm) => (mm * 100).roundToDouble() / 100;
}

/// Whether [paper] is US Letter, give or take a millimetre.
bool isLetter(PaperSize paper) =>
    (paper.width - PaperSize.letter.width).abs() < 1 &&
    (paper.height - PaperSize.letter.height).abs() < 1;

LabelPaper _a4(
  PaperMaker maker,
  String code,
  int columns,
  int rows,
  double w,
  double h, {
  double columnGap = 0,
  double rowGap = 0,
  List<String> also = const <String>[],
}) => LabelPaper.centred(
  id: '${maker.name}-${code.toLowerCase()}',
  maker: maker,
  code: code,
  paper: PaperSize.a4,
  columns: columns,
  rows: rows,
  labelWidth: w,
  labelHeight: h,
  columnGap: columnGap,
  rowGap: rowGap,
  also: also,
);

LabelPaper _letter(
  String code,
  int columns,
  int rows,
  double wIn,
  double hIn, {
  double columnGapIn = 0,
  List<String> also = const <String>[],
}) => LabelPaper.centred(
  id: 'averyUs-$code',
  maker: PaperMaker.averyUs,
  code: code,
  paper: PaperSize.letter,
  columns: columns,
  rows: rows,
  labelWidth: inch(wIn),
  labelHeight: inch(hIn),
  columnGap: inch(columnGapIn),
  also: also,
);

/// Avery's gap between columns on its A4 sheets: a tenth of an inch.
const double _averyGap = 2.54;

/// The label paper sold in shops, by maker. Sizes are the makers'
/// published ones; the labels sit in the middle of the page, as the makers'
/// templates put them.
final List<LabelPaper> paperCatalogue = <LabelPaper>[
  // Avery, A4 (UK and Europe): laser L, inkjet J of the same layout.
  _a4(
    PaperMaker.avery,
    'L7160',
    3,
    7,
    63.5,
    38.1,
    columnGap: _averyGap,
    also: <String>['J8160'],
  ),
  _a4(
    PaperMaker.avery,
    'L7159',
    3,
    8,
    63.5,
    33.9,
    columnGap: _averyGap,
    also: <String>['J8159'],
  ),
  _a4(
    PaperMaker.avery,
    'L7161',
    3,
    6,
    63.5,
    46.6,
    columnGap: _averyGap,
    also: <String>['J8161'],
  ),
  _a4(
    PaperMaker.avery,
    'L7162',
    2,
    8,
    99.1,
    33.9,
    columnGap: _averyGap,
    also: <String>['J8162'],
  ),
  _a4(
    PaperMaker.avery,
    'L7163',
    2,
    7,
    99.1,
    38.1,
    columnGap: _averyGap,
    also: <String>['J8163'],
  ),
  _a4(PaperMaker.avery, 'L7164', 3, 4, 63.5, 72, columnGap: _averyGap),
  _a4(
    PaperMaker.avery,
    'L7165',
    2,
    4,
    99.1,
    67.7,
    columnGap: _averyGap,
    also: <String>['J8165'],
  ),
  _a4(
    PaperMaker.avery,
    'L7166',
    2,
    3,
    99.1,
    93.1,
    columnGap: _averyGap,
    also: <String>['J8166'],
  ),
  _a4(PaperMaker.avery, 'L7167', 1, 1, 199.6, 289.1, also: <String>['J8167']),
  _a4(PaperMaker.avery, 'L7168', 1, 2, 199.6, 143.5, also: <String>['J8168']),
  _a4(
    PaperMaker.avery,
    'L7169',
    2,
    2,
    99.1,
    139,
    columnGap: _averyGap,
    also: <String>['J8169'],
  ),
  _a4(
    PaperMaker.avery,
    'L7173',
    2,
    5,
    99.1,
    57,
    columnGap: _averyGap,
    also: <String>['J8173'],
  ),
  _a4(
    PaperMaker.avery,
    'L7651',
    5,
    13,
    38.1,
    21.2,
    columnGap: _averyGap,
    also: <String>['J8651'],
  ),
  _a4(PaperMaker.avery, 'L7654', 4, 10, 45.7, 25.4, columnGap: _averyGap),
  _a4(PaperMaker.avery, 'L4732', 5, 16, 35.6, 16.9, columnGap: _averyGap),
  // Avery Zweckform, A4 (Germany and central Europe).
  _a4(PaperMaker.zweckform, '3474', 3, 8, 70, 37),
  _a4(PaperMaker.zweckform, '3475', 3, 8, 70, 36),
  _a4(PaperMaker.zweckform, '3422', 3, 8, 70, 35),
  _a4(PaperMaker.zweckform, '3652', 3, 7, 70, 42.3),
  _a4(PaperMaker.zweckform, '3669', 3, 5, 70, 50.8),
  _a4(PaperMaker.zweckform, '3651', 4, 10, 52.5, 29.7),
  _a4(PaperMaker.zweckform, '3657', 4, 10, 48.5, 25.4),
  _a4(PaperMaker.zweckform, '3653', 2, 7, 105, 42.3),
  _a4(PaperMaker.zweckform, '3425', 2, 5, 105, 57),
  _a4(PaperMaker.zweckform, '3427', 2, 4, 105, 74),
  _a4(PaperMaker.zweckform, '3483', 2, 2, 105, 148),
  _a4(PaperMaker.zweckform, '3478', 1, 1, 210, 297),
  // Herma, A4.
  _a4(PaperMaker.herma, '4360', 3, 8, 70, 36, also: <String>['4453']),
  _a4(PaperMaker.herma, '4695', 3, 8, 70, 37),
  _a4(PaperMaker.herma, '4677', 3, 7, 63.5, 38.1, columnGap: _averyGap),
  _a4(PaperMaker.herma, '4676', 2, 2, 105, 148),
  // Avery, US Letter: sizes in inches.
  _letter(
    '5160',
    3,
    10,
    2.625,
    1,
    columnGapIn: 0.125,
    also: <String>['8160', '5260', '5960', '18160'],
  ),
  _letter('5161', 2, 10, 4, 1, columnGapIn: 0.1875, also: <String>['8161']),
  _letter('5162', 2, 7, 4, 4 / 3, columnGapIn: 0.1875, also: <String>['8162']),
  _letter(
    '5163',
    2,
    5,
    4,
    2,
    columnGapIn: 0.1875,
    also: <String>['8163', '5263'],
  ),
  _letter('5164', 2, 3, 4, 10 / 3, columnGapIn: 0.1875, also: <String>['8164']),
  _letter('5167', 4, 20, 1.75, 0.5, columnGapIn: 0.3, also: <String>['8167']),
  _letter('5195', 4, 15, 1.75, 2 / 3, columnGapIn: 0.31),
  _letter('5168', 2, 2, 3.5, 5, columnGapIn: 0.5, also: <String>['8168']),
  _letter('5126', 1, 2, 8.5, 5.5, also: <String>['8126']),
  _letter('5165', 1, 1, 8.5, 11, also: <String>['8165']),
];

/// The paper of [id] in the catalogue or among [mine].
LabelPaper? paperById(
  String? id, {
  List<LabelPaper> mine = const <LabelPaper>[],
}) {
  for (final LabelPaper p in <LabelPaper>[...mine, ...paperCatalogue]) {
    if (p.id == id) {
      return p;
    }
  }
  return null;
}

/// The filters of the catalogue (board ZxsCreatePaper).
enum PaperFilter { all, avery, herma, averyUs, mine }

/// The papers of [all] that [filter] and [query] keep. A query searches
/// every size of paper; without one only sheets of [size] are kept.
List<LabelPaper> filterPapers(
  List<LabelPaper> all, {
  required PaperFilter filter,
  required String query,
  required PaperSize size,
}) {
  final bool searching = query.trim().isNotEmpty;
  return <LabelPaper>[
    for (final LabelPaper p in all)
      if ((searching || p.paper == size) &&
          p.matches(query) &&
          switch (filter) {
            PaperFilter.all => true,
            PaperFilter.avery =>
              p.maker == PaperMaker.avery || p.maker == PaperMaker.zweckform,
            PaperFilter.herma => p.maker == PaperMaker.herma,
            PaperFilter.averyUs => p.maker == PaperMaker.averyUs,
            PaperFilter.mine => p.maker == PaperMaker.mine,
          })
        p,
  ];
}
