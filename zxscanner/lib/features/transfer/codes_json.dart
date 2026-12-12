import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/code_details.dart';
import '../../data/db/tables.dart';
import '../../data/transfer.dart';

/// ZXScanner's JSON files: a list of codes, or a backup of everything.
///
/// One object, its keys in this order; a key whose value is empty is left
/// out, and readers skip keys they do not know:
///
/// ```json
/// {
///   "app": "ZXScanner",
///   "type": "codes",                 // or "backup"
///   "version": 1,
///   "exportedAt": "2026-12-11T09:00:00.000Z",
///   "codes": [{
///     "text": "https://pub.dev",       // what the code holds
///     "format": "qrCode",              // the library's format name
///     "kind": "url",
///     "title": "pub.dev",
///     "createdAt": "2026-12-10T18:04:05.123Z",
///     "origin": "camera",              // camera, image, pdf, screen, …
///     "favourite": true,
///     "note": "…", "folder": "Work", "tags": ["a", "b"],
///     "batch": true,                   // the folder is a saved batch
///     "latitude": 40.18, "longitude": 44.51,
///     "bytes": "<base64>",             // binary codes
///     "source": "scan.pdf, page 2",
///     "design": "{…}",                 // how a created code is drawn
///     "picture": "<base64>",           // the code as scanned
///     "details": {"version": "4", …},  // what the engine told of it
///     "id": "…"                        // backups: links My codes
///   }],
///   // Backups only:
///   "folders": ["Work", "Home"],       // in their order
///   "tags": ["a", "b"],
///   "styles": [{"name": "Mint", "style": "{…}"}],
///   "myCodes": ["<code id>"]           // in their order
/// }
/// ```
const String jsonApp = 'ZXScanner';
const int jsonVersion = 1;

/// [codes] as a JSON file of type `codes`.
String codesJson(List<TransferCode> codes, DateTime now) => _encode(
  <String, Object?>{
    'app': jsonApp,
    'type': 'codes',
    'version': jsonVersion,
    'exportedAt': now.toUtc().toIso8601String(),
    'codes': <Object?>[for (final TransferCode c in codes) _code(c, id: false)],
  },
);

/// [backup] as a JSON file of type `backup`.
String backupJson(Backup backup, DateTime now) => _encode(<String, Object?>{
  'app': jsonApp,
  'type': 'backup',
  'version': jsonVersion,
  'exportedAt': now.toUtc().toIso8601String(),
  'codes': <Object?>[
    for (final TransferCode c in backup.codes) _code(c, id: true),
  ],
  'folders': backup.folders,
  'tags': backup.tags,
  'styles': <Object?>[
    for (final TransferStyle s in backup.styles)
      <String, Object?>{'name': s.name, 'style': s.style},
  ],
  'myCodes': backup.myCodes,
});

String _encode(Map<String, Object?> json) =>
    const JsonEncoder.withIndent('  ').convert(json);

Map<String, Object?> _code(TransferCode c, {required bool id}) =>
    <String, Object?>{
      'text': c.payload,
      'format': c.format,
      if (c.kind.isNotEmpty) 'kind': c.kind,
      if (c.title.isNotEmpty) 'title': c.title,
      'createdAt': ?c.createdAt?.toUtc().toIso8601String(),
      'origin': c.origin.name,
      if (c.favourite) 'favourite': true,
      'note': ?c.note,
      'folder': ?c.folder,
      if (c.batch && c.folder != null) 'batch': true,
      if (c.tags.isNotEmpty) 'tags': c.tags,
      'latitude': ?c.latitude,
      'longitude': ?c.longitude,
      if (c.bytes case final Uint8List b) 'bytes': base64Encode(b),
      'source': ?c.sourceDetail,
      'design': ?c.design,
      if (c.picture case final Uint8List p) 'picture': base64Encode(p),
      'details': ?codeDetailsJson(c.details),
      if (id) 'id': ?c.id,
    };

/// What a ZXScanner JSON file holds: a [Backup] or a list of codes.
/// Throws [FormatException] for any other JSON.
Object readZxJson(String text) {
  final Object? json = jsonDecode(text);
  if (json is! Map<String, Object?> || json['app'] != jsonApp) {
    throw const FormatException('Not a ZXScanner file');
  }
  final List<TransferCode> codes = <TransferCode>[
    for (final Object? c in _list(json['codes']))
      if (c is Map<String, Object?>) ?_readCode(c),
  ];
  return switch (json['type']) {
    'backup' => Backup(
      codes: codes,
      folders: _strings(json['folders']),
      tags: _strings(json['tags']),
      styles: <TransferStyle>[
        for (final Object? s in _list(json['styles']))
          if (s case {'name': final String name, 'style': final String style})
            (name: name, style: style),
      ],
      myCodes: _strings(json['myCodes']),
    ),
    'codes' => codes,
    _ => throw const FormatException('Not a ZXScanner file'),
  };
}

TransferCode? _readCode(Map<String, Object?> c) {
  final Object? text = c['text'];
  final Object? format = c['format'];
  if (text is! String || format is! String) {
    return null;
  }
  final Uint8List? bytes = _base64(c['bytes']);
  return TransferCode(
    payload: text,
    format: format,
    createdAt: switch (c['createdAt']) {
      final String at => DateTime.tryParse(at)?.toUtc(),
      _ => null,
    },
    origin: CodeOrigin.values.asNameMap()[c['origin']] ?? CodeOrigin.imported,
    kind: c['kind'] as String? ?? 'text',
    title: c['title'] as String? ?? '',
    bytes: bytes,
    favourite: c['favourite'] == true,
    note: c['note'] as String?,
    folder: c['folder'] as String?,
    batch: c['batch'] == true,
    tags: _strings(c['tags']),
    latitude: (c['latitude'] as num?)?.toDouble(),
    longitude: (c['longitude'] as num?)?.toDouble(),
    sourceDetail: c['source'] as String?,
    design: c['design'] as String?,
    picture: _base64(c['picture']),
    details: switch (c['details']) {
      final Map<String, Object?> details => jsonEncode(details),
      _ => null,
    },
    id: c['id'] as String?,
  );
}

/// The bytes of a base64 field; `null` without one, or for a broken one.
Uint8List? _base64(Object? json) {
  if (json is! String) {
    return null;
  }
  try {
    return base64Decode(json);
  } on FormatException {
    return null;
  }
}

List<Object?> _list(Object? json) => json is List<Object?> ? json : <Object?>[];

List<String> _strings(Object? json) => <String>[
  for (final Object? s in _list(json))
    if (s is String) s,
];
