import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/scanner.dart';

/// What a file to read holds.
enum ImportKind {
  /// A picture: JPEG, PNG, GIF, BMP, WebP, HEIC and what else the system
  /// decodes.
  image,

  /// A PDF: every page is read.
  pdf,

  /// Text copied to the clipboard: read as the content of a code.
  text,

  /// A picture of an area of the screen: read as a picture, saved with the
  /// screen as where the codes came from.
  screen;

  /// Whether it is read as a picture.
  bool get isPicture => this == image || this == screen;
}

/// The kind of a file by its name, `null` for one that is neither a
/// picture nor a PDF.
ImportKind? importKindOf(String name) {
  final int dot = name.lastIndexOf('.');
  final String ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  if (ext == 'pdf') {
    return ImportKind.pdf;
  }
  return imageExtensions.contains(ext) ? ImportKind.image : null;
}

/// The picture files offered by the file picker.
const List<String> imageExtensions = <String>[
  'jpg',
  'jpeg',
  'png',
  'gif',
  'bmp',
  'webp',
  'heic',
  'heif',
];

/// One file, photo or clipboard text to read.
@immutable
final class ImportFile {
  const ImportFile({
    required this.name,
    required this.kind,
    this.bytes,
    this.text,
    this.tooLarge = false,
  });

  /// A picture or a PDF.
  const ImportFile.data({
    required this.name,
    required this.kind,
    required Uint8List this.bytes,
  }) : text = null,
       tooLarge = false;

  /// Text from the clipboard.
  const ImportFile.text(String this.text, {required this.name})
    : kind = ImportKind.text,
      bytes = null,
      tooLarge = false;

  /// A picture or a PDF larger than the app reads (`FileLimit.picture`),
  /// left unread.
  const ImportFile.tooLarge({required this.name, required this.kind})
    : bytes = null,
      text = null,
      tooLarge = true;

  /// The file name, or a word for where it came from ("Clipboard").
  final String name;
  final ImportKind kind;
  final Uint8List? bytes;
  final String? text;

  /// Larger than the app reads: [bytes] is `null`.
  final bool tooLarge;
}

/// A code found in a file.
@immutable
final class FoundCode {
  const FoundCode({
    required this.barcode,
    required this.file,
    this.page,
    this.part = false,
    this.id,
  });

  final Barcode barcode;

  /// The name of its file.
  final String file;

  /// Its page in a PDF, from 1.
  final int? page;

  /// Found in a part of a photo, cropped to the code.
  final bool part;

  /// Its id in History, once saved.
  final String? id;

  FoundCode saved(String id) =>
      FoundCode(barcode: barcode, file: file, page: page, part: part, id: id);
}

/// A page of a PDF as read: how many codes, and a small picture of it.
@immutable
final class PageRead {
  const PageRead({
    required this.codes,
    this.thumbnail,
    this.thumbnailWidth = 0,
    this.thumbnailHeight = 0,
  });

  final List<Barcode> codes;

  /// BGRA pixels of a small picture of the page.
  final Uint8List? thumbnail;
  final int thumbnailWidth;
  final int thumbnailHeight;
}

/// Why a file gave no codes.
enum FileProblem {
  /// Not a picture or a PDF the app can read.
  unreadable,

  /// A PDF with a password the user did not give.
  locked,

  /// Larger than the app reads (`FileLimit.picture`).
  tooLarge,
}

/// What became of one file.
@immutable
final class FileOutcome {
  const FileOutcome({
    required this.name,
    required this.kind,
    this.pages = const <PageRead>[],
    this.problem,
    this.bytes,
  });

  final String name;
  final ImportKind kind;

  /// A picture without codes, kept to read a part of it.
  final Uint8List? bytes;

  /// The pages of a PDF, as far as they were read.
  final List<PageRead> pages;
  final FileProblem? problem;
}

/// Where an import is.
enum ImportPhase { idle, reading, done }

/// A PDF waiting for its password.
@immutable
final class PasswordRequest {
  const PasswordRequest({required this.file, this.wrong = false});

  final String file;

  /// The last password was wrong.
  final bool wrong;
}

/// The files being read and the codes found in them.
@immutable
final class ImportState {
  const ImportState({
    this.phase = ImportPhase.idle,
    this.files = const <FileOutcome>[],
    this.found = const <FoundCode>[],
    this.fileCount = 0,
    this.current,
    this.page = 0,
    this.pageCount = 0,
    this.timeLeft,
    this.password,
    this.folder,
    this.stopped = false,
  });

  final ImportPhase phase;

  /// The files done so far, in order.
  final List<FileOutcome> files;

  /// Every code found so far, in the order read.
  final List<FoundCode> found;

  /// How many files there are in all.
  final int fileCount;

  /// The name of the file being read.
  final String? current;

  /// The page being read, from 1, and how many the PDF has.
  final int page;
  final int pageCount;

  /// About how long the rest takes, once it can be told.
  final Duration? timeLeft;

  /// A PDF waiting for its password.
  final PasswordRequest? password;

  /// The name of the History folder the codes were saved in, if any.
  final String? folder;

  /// Stop was pressed: what was found is kept.
  final bool stopped;

  /// The one picture of this import without codes, which a part of can
  /// be read; `null` once codes are found.
  FileOutcome? get croppable =>
      found.isEmpty &&
          files.length == 1 &&
          files.single.kind.isPicture &&
          files.single.bytes != null
      ? files.single
      : null;

  /// The one PDF of this import, if it is the only file.
  FileOutcome? get singlePdf =>
      files.length == 1 && files.single.kind == ImportKind.pdf
      ? files.single
      : null;

  ImportState copyWith({
    ImportPhase? phase,
    List<FileOutcome>? files,
    List<FoundCode>? found,
    int? fileCount,
    ValueGetter<String?>? current,
    int? page,
    int? pageCount,
    ValueGetter<Duration?>? timeLeft,
    ValueGetter<PasswordRequest?>? password,
    ValueGetter<String?>? folder,
    bool? stopped,
  }) => ImportState(
    phase: phase ?? this.phase,
    files: files ?? this.files,
    found: found ?? this.found,
    fileCount: fileCount ?? this.fileCount,
    current: current == null ? this.current : current(),
    page: page ?? this.page,
    pageCount: pageCount ?? this.pageCount,
    timeLeft: timeLeft == null ? this.timeLeft : timeLeft(),
    password: password == null ? this.password : password(),
    folder: folder == null ? this.folder : folder(),
    stopped: stopped ?? this.stopped,
  );
}
