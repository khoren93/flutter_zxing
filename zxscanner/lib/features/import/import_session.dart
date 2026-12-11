import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';

import '../../app/preferences.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart';
import '../../platform/code_readers.dart';
import 'import_models.dart';

/// The words an import saves to History with, in the app's language.
@immutable
final class ImportLabels {
  const ImportLabels({required this.where, required this.folder});

  /// Where a code was found: its file, and its page or that it was in a
  /// part of a photo.
  final String Function(FoundCode code) where;

  /// The name of the folder for the codes of [files].
  final String Function(List<String> files) folder;
}

/// A code made of copied text: no picture, the text is its content.
Barcode textCode(String text) => Barcode(
  format: BarcodeFormat.unknown,
  text: text,
  bytes: Uint8List.fromList(utf8.encode(text)),
  position: const BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset.zero,
    bottomRight: Offset.zero,
    bottomLeft: Offset.zero,
  ),
);

/// Reads pictures, PDFs and copied text, one file after another, and saves
/// what it finds to History: in a folder of its own when there are two
/// codes or more.
class ImportSession extends Notifier<ImportState> {
  @override
  ImportState build() => const ImportState();

  /// Bumped by every import, so that a stopped one stops for good.
  int _run = 0;
  Completer<String?>? _answer;

  /// Reads [files], instead of any import before.
  Future<void> start(List<ImportFile> files, ImportLabels labels) async {
    stop();
    final int run = ++_run;
    state = ImportState(phase: ImportPhase.reading, fileCount: files.length);
    final CodeReaders readers = ref.read(codeReadersProvider);
    final Stopwatch clock = Stopwatch()..start();
    int pagesRead = 0;
    for (final ImportFile file in files) {
      if (run != _run) {
        return;
      }
      state = state.copyWith(
        current: () => file.name,
        page: 0,
        pageCount: 0,
        timeLeft: () => null,
      );
      final FileOutcome outcome = switch (file.kind) {
        _ when file.tooLarge => FileOutcome(
          name: file.name,
          kind: file.kind,
          problem: FileProblem.tooLarge,
        ),
        ImportKind.text => _text(file),
        ImportKind.image || ImportKind.screen => await _image(readers, file),
        ImportKind.pdf => await _pdf(readers, file, run, () {
          pagesRead++;
          return clock.elapsed ~/ pagesRead;
        }),
      };
      if (run != _run) {
        return;
      }
      state = state.copyWith(files: <FileOutcome>[...state.files, outcome]);
      if (state.stopped) {
        break;
      }
    }
    await _save(run, labels);
  }

  FileOutcome _text(ImportFile file) {
    _found(<Barcode>[textCode(file.text ?? '')], file.name, null);
    return FileOutcome(name: file.name, kind: file.kind);
  }

  Future<FileOutcome> _image(CodeReaders readers, ImportFile file) async {
    try {
      final List<Barcode> codes = await readers.readImage(file.bytes!);
      _found(codes, file.name, null);
      return FileOutcome(
        name: file.name,
        kind: file.kind,
        // Kept to read a part of it (Crop to the code).
        bytes: codes.isEmpty ? file.bytes : null,
      );
    } on ImageDecodeException {
      return FileOutcome(
        name: file.name,
        kind: file.kind,
        problem: FileProblem.unreadable,
      );
    } on EngineException {
      return FileOutcome(
        name: file.name,
        kind: file.kind,
        problem: FileProblem.unreadable,
      );
    }
  }

  Future<FileOutcome> _pdf(
    CodeReaders readers,
    ImportFile file,
    int run,
    Duration Function() pageTime,
  ) async {
    final OpenPdf? pdf = await _open(readers, file, run);
    if (pdf == null) {
      return FileOutcome(
        name: file.name,
        kind: file.kind,
        problem: _unreadable ? FileProblem.unreadable : FileProblem.locked,
      );
    }
    final List<PageRead> pages = <PageRead>[];
    try {
      final int count = pdf.pageCount;
      state = state.copyWith(pageCount: count);
      for (int i = 0; i < count; i++) {
        if (run != _run || state.stopped) {
          break;
        }
        state = state.copyWith(page: i + 1);
        final PageRead page = await pdf.readPage(i);
        pages.add(page);
        _found(page.codes, file.name, i + 1);
        final Duration perPage = pageTime();
        final int left = count - i - 1;
        // Told after two pages, when the time a page takes is known.
        state = state.copyWith(
          timeLeft: () => i >= 1 && left > 0 ? perPage * left : null,
        );
      }
    } on Object {
      // A page the engine cannot read ends the file; the pages before
      // it stay.
    } finally {
      await pdf.close();
    }
    return FileOutcome(name: file.name, kind: file.kind, pages: pages);
  }

  bool _unreadable = false;

  /// Opens a PDF, asking for its password as long as it is wrong; `null`
  /// when the user skips it or it is not a PDF.
  Future<OpenPdf?> _open(CodeReaders readers, ImportFile file, int run) async {
    _unreadable = false;
    String? password;
    while (true) {
      try {
        return await readers.openPdf(file.bytes!, password: password);
      } on PdfPasswordNeeded catch (e) {
        if (run != _run || state.stopped) {
          return null;
        }
        final Completer<String?> answer = _answer = Completer<String?>();
        state = state.copyWith(
          password: () => PasswordRequest(file: file.name, wrong: e.wrong),
        );
        password = await answer.future;
        _answer = null;
        state = state.copyWith(password: () => null);
        if (password == null) {
          return null;
        }
      } on FormatException {
        _unreadable = true;
        return null;
      } on EngineException {
        _unreadable = true;
        return null;
      }
    }
  }

  void _found(
    List<Barcode> codes,
    String file,
    int? page, {
    bool part = false,
  }) {
    if (codes.isEmpty) {
      return;
    }
    state = state.copyWith(
      found: <FoundCode>[
        ...state.found,
        for (final Barcode b in codes)
          FoundCode(barcode: b, file: file, page: page, part: part),
      ],
    );
  }

  /// Reads [part] of the one photo without codes ([ImportState.croppable]),
  /// in fractions of its width and height, and saves what it finds as any
  /// import does. Gives how many codes were found: none leaves the import
  /// as it was.
  Future<int> readPart(Rect part, ImportLabels labels) async {
    final FileOutcome? photo = state.croppable;
    if (photo == null || state.phase != ImportPhase.done) {
      return 0;
    }
    final int run = _run;
    final List<Barcode> codes;
    try {
      codes = await ref.read(codeReadersProvider).readPart(photo.bytes!, part);
    } on ImageDecodeException {
      return 0;
    } on EngineException {
      return 0;
    }
    if (run != _run || codes.isEmpty) {
      return 0;
    }
    _found(codes, photo.name, null, part: true);
    await _save(run, labels);
    return codes.length;
  }

  Future<void> _save(int run, ImportLabels labels) async {
    if (run != _run) {
      return;
    }
    final List<FoundCode> found = state.found;
    final HistoryRepository history = ref.read(historyProvider);
    String? folder;
    String? folderName;
    if (found.length > 1) {
      folderName = labels.folder(<String>[
        for (final FileOutcome f in state.files) f.name,
      ]);
      folder = (await history.addFolder(folderName)).id;
    }
    final List<int> kept = <int>[];
    final List<NewCode> codes = <NewCode>[];
    // From pictures, PDFs and the screen only a matrix code's modules are
    // kept: there is no cut-out of a camera frame.
    final bool pictures = ref.read(picturesProvider);
    for (int i = 0; i < found.length; i++) {
      final FoundCode code = found[i];
      final NewCode? entry = scannedCode(
        code.barcode,
        switch (_kindOf(code.file)) {
          ImportKind.pdf => CodeOrigin.pdf,
          ImportKind.text => CodeOrigin.shared,
          ImportKind.screen => CodeOrigin.screen,
          _ => CodeOrigin.image,
        },
        folderId: folder,
        sourceDetail: labels.where(code),
        picture: pictures ? ModulePicture.of(code.barcode)?.bytes : null,
      );
      if (entry != null) {
        kept.add(i);
        codes.add(entry);
      }
    }
    final List<CodeRow> rows = await history.addAll(codes);
    if (run != _run) {
      return;
    }
    final List<FoundCode> saved = List<FoundCode>.of(found);
    for (int j = 0; j < kept.length; j++) {
      saved[kept[j]] = found[kept[j]].saved(rows[j].id);
    }
    state = state.copyWith(
      phase: ImportPhase.done,
      found: saved,
      current: () => null,
      timeLeft: () => null,
      folder: () => folderName,
    );
  }

  ImportKind _kindOf(String file) => state.files
      .firstWhere(
        (FileOutcome f) => f.name == file,
        orElse: () => const FileOutcome(name: '', kind: ImportKind.image),
      )
      .kind;

  /// Answers the password request: `null` skips the file.
  void answerPassword(String? password) => _answer?.complete(password);

  /// Stops reading; what was found is kept and saved.
  void stop() {
    if (state.phase != ImportPhase.reading) {
      return;
    }
    state = state.copyWith(stopped: true);
    _answer?.complete(null);
  }

  /// Forgets the import.
  void clear() {
    stop();
    _run++;
    state = const ImportState();
  }
}

/// The current import.
final NotifierProvider<ImportSession, ImportState> importSessionProvider =
    NotifierProvider<ImportSession, ImportState>(ImportSession.new);
