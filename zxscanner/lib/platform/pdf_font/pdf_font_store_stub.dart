import '../pdf_font.dart';

/// The web has no app folder: the font is kept until the page is closed.
PdfFontStore systemPdfFontStore() => MemoryPdfFontStore();
