// The line icons of the ZXScanner design: SVG path data in a 24 x 24 box,
// drawn by ScannerIcon. To add an icon, copy its path data: ScannerIconData
// reads M, L, H, V, A, C, Q and Z, so write S and T as C and Q, and circles
// and rectangles as paths.

import 'package:flutter_zxing/scanner.dart';

/// The app's line icons: the canvas set, drawn by [ScannerIcon].
abstract final class ZxIcons {
  /// `area`
  static const ScannerIconData area = ScannerIconData(
    stroke: 'M4 8V5a1 1 0 0 1 1-1h3M16 4h3a1 1 0 0 1 1 1v3M20 16v3a1 1 0 0 1-1 1h-3M8 20H5a1 1 0 0 1-1-1v-3M9 8H15A1 1 0 0 1 16 9V15A1 1 0 0 1 15 16H9A1 1 0 0 1 8 15V9A1 1 0 0 1 9 8Z',
  );

  /// `back`
  static const ScannerIconData back = ScannerIconData(stroke: 'M15 5l-7 7 7 7');

  /// `barcode`: a linear code in a list (board ZxsResultBatch).
  static const ScannerIconData barcode = ScannerIconData(
    stroke: 'M4 6v12M7 6v12M10 6v12M14 6v12M16 6v12M20 6v12',
  );

  /// `binary`
  static const ScannerIconData binary = ScannerIconData(
    stroke: 'M7 4v6M5 4h2M5 10h4M15 4H16A2 2 0 0 1 18 6V8A2 2 0 0 1 16 10H15A2 2 0 0 1 13 8V6A2 2 0 0 1 15 4ZM7 14H8A2 2 0 0 1 10 16V18A2 2 0 0 1 8 20H7A2 2 0 0 1 5 18V16A2 2 0 0 1 7 14ZM17 14v6M15 14h2M15 20h4',
  );

  /// `book`
  static const ScannerIconData book = ScannerIconData(
    stroke: 'M12 6a5 5 0 0 0-8-1v14a5 5 0 0 1 8 1 5 5 0 0 1 8-1V5a5 5 0 0 0-8 1zM12 6v14',
  );

  /// `box`
  static const ScannerIconData box = ScannerIconData(
    stroke: 'M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10',
  );

  /// `calendar`
  static const ScannerIconData calendar = ScannerIconData(
    stroke: 'M5 5H19A2 2 0 0 1 21 7V19A2 2 0 0 1 19 21H5A2 2 0 0 1 3 19V7A2 2 0 0 1 5 5ZM3 10h18M8 3v4M16 3v4',
  );

  /// `camera`
  static const ScannerIconData camera = ScannerIconData(
    stroke: 'M3 8.5A1.5 1.5 0 0 1 4.5 7H7l1.5-2h7L17 7h2.5A1.5 1.5 0 0 1 21 8.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5zM8.5 13A3.5 3.5 0 1 0 15.5 13A3.5 3.5 0 1 0 8.5 13Z',
  );

  /// `camera_off`
  static const ScannerIconData cameraOff = ScannerIconData(
    stroke: 'M3 8.5A1.5 1.5 0 0 1 4.5 7H7l1.5-2h7L17 7h2.5A1.5 1.5 0 0 1 21 8.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5zM4 4l16 16',
  );

  /// `car`
  static const ScannerIconData car = ScannerIconData(
    stroke: 'M5 16v-5l2-5h10l2 5v5M3 16h18v3H3zM5 11h14',
  );

  /// `card`
  static const ScannerIconData card = ScannerIconData(
    stroke: 'M5 5H19A2 2 0 0 1 21 7V17A2 2 0 0 1 19 19H5A2 2 0 0 1 3 17V7A2 2 0 0 1 5 5ZM3 10h18M7 15h3',
  );

  /// `check`
  static const ScannerIconData check = ScannerIconData(
    stroke: 'M5 12.5l4.5 4.5L19 7.5',
  );

  /// `chev`
  static const ScannerIconData chev = ScannerIconData(stroke: 'M9 6l6 6-6 6');

  /// `chev_down`
  static const ScannerIconData chevDown = ScannerIconData(
    stroke: 'M6 9l6 6 6-6',
  );

  /// `close`
  static const ScannerIconData close = ScannerIconData(
    stroke: 'M6 6l12 12M18 6L6 18',
  );

  /// `cloud`
  static const ScannerIconData cloud = ScannerIconData(
    stroke: 'M7 18h10a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.5 3.5 0 0 0 7 18z',
  );

  /// `code`
  static const ScannerIconData code = ScannerIconData(
    stroke: 'M8 7l-5 5 5 5M16 7l5 5-5 5M14 4l-4 16',
  );

  /// `coin`
  static const ScannerIconData coin = ScannerIconData(
    stroke: 'M3 12A9 9 0 1 0 21 12A9 9 0 1 0 3 12ZM9.5 8h4a2 2 0 0 1 0 4h-4m0 0h4.5a2 2 0 0 1 0 4H9.5zM11 6v2M11 16v2',
  );

  /// `copy`
  static const ScannerIconData copy = ScannerIconData(
    stroke: 'M10 8H18A2 2 0 0 1 20 10V18A2 2 0 0 1 18 20H10A2 2 0 0 1 8 18V10A2 2 0 0 1 10 8ZM16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2',
  );

  /// `create`
  static const ScannerIconData create = ScannerIconData(
    stroke: 'M5.5 4H9.5A1.5 1.5 0 0 1 11 5.5V9.5A1.5 1.5 0 0 1 9.5 11H5.5A1.5 1.5 0 0 1 4 9.5V5.5A1.5 1.5 0 0 1 5.5 4ZM5.5 13H9.5A1.5 1.5 0 0 1 11 14.5V18.5A1.5 1.5 0 0 1 9.5 20H5.5A1.5 1.5 0 0 1 4 18.5V14.5A1.5 1.5 0 0 1 5.5 13ZM14.5 4H18.5A1.5 1.5 0 0 1 20 5.5V9.5A1.5 1.5 0 0 1 18.5 11H14.5A1.5 1.5 0 0 1 13 9.5V5.5A1.5 1.5 0 0 1 14.5 4ZM16.5 14v6M13.5 17h6',
  );

  /// `device`
  static const ScannerIconData device = ScannerIconData(
    stroke: 'M9 2H15A2 2 0 0 1 17 4V20A2 2 0 0 1 15 22H9A2 2 0 0 1 7 20V4A2 2 0 0 1 9 2ZM11 18h2',
  );

  /// `download`
  static const ScannerIconData download = ScannerIconData(
    stroke: 'M12 4v12M7 11l5 5 5-5M5 20h14',
  );

  /// `eye`
  static const ScannerIconData eye = ScannerIconData(
    stroke: 'M2 12C2 12 5.5 5 12 5C18.5 5 22 12 22 12C22 12 18.5 19 12 19C5.5 19 2 12 2 12ZM9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12Z',
  );

  /// `eye_off`
  static const ScannerIconData eyeOff = ScannerIconData(
    stroke: 'M3 3l18 18M10.6 6.1A10 10 0 0 1 12 6C17.5 6 21 12 21 12A17 17 0 0 1 18 15.6M6.4 7.6A16 16 0 0 0 3 12C3 12 6.5 18 12 18A9.6 9.6 0 0 0 16.2 17',
  );

  /// `faceid`
  static const ScannerIconData faceid = ScannerIconData(
    stroke: 'M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M9 9v1M15 9v1M12 9v4h-1M9 15.5a4 4 0 0 0 6 0',
  );

  /// `file`
  static const ScannerIconData file = ScannerIconData(
    stroke:
        'M6 3h8l4 4v13a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM14 3v4h4',
  );

  /// `filter`
  static const ScannerIconData filter = ScannerIconData(
    stroke: 'M4 5h16l-6 8v6l-4-2v-4z',
  );

  /// `fingerprint`
  static const ScannerIconData fingerprint = ScannerIconData(
    stroke: 'M6.5 7.5A7 7 0 0 1 19 12v1.5M5 11.5a7 7 0 0 0 .6 3M8.5 10A4 4 0 0 1 16 12v2a9 9 0 0 1-1 4M12 12v2.5a6 6 0 0 1-1.5 4M8 13v1a8 8 0 0 0 1 3.5',
  );

  /// `focus`
  static const ScannerIconData focus = ScannerIconData(
    stroke:
        'M9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12ZM12 2v3M12 19v3M2 12h3M19 12h3',
  );

  /// `folder`
  static const ScannerIconData folder = ScannerIconData(
    stroke: 'M4 6a2 2 0 0 1 2-2h4l2 2h6a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2z',
  );

  /// `globe`
  static const ScannerIconData globe = ScannerIconData(
    stroke: 'M3 12A9 9 0 1 0 21 12A9 9 0 1 0 3 12ZM3 12h18M12 3a14 14 0 0 1 0 18M12 3a14 14 0 0 0 0 18',
  );

  /// `hash`
  static const ScannerIconData hash = ScannerIconData(
    stroke: 'M5 9h14M5 15h14M10 4L8 20M16 4l-2 16',
  );

  /// `heart`
  static const ScannerIconData heart = ScannerIconData(
    stroke: 'M12 20C12 20 4.5 15.4 3 10.5C2 7 4.5 4.5 7.3 4.5C9.3 4.5 10.8 5.7 12 7.3C13.2 5.7 14.7 4.5 16.7 4.5C19.5 4.5 22 7 21 10.5C19.5 15.4 12 20 12 20Z',
  );

  /// `history`
  static const ScannerIconData history = ScannerIconData(
    stroke: 'M3.5 12A8.5 8.5 0 1 0 20.5 12A8.5 8.5 0 1 0 3.5 12ZM12 7.5V12l3 2',
  );

  /// `home`
  static const ScannerIconData home = ScannerIconData(
    stroke: 'M3 11l9-7 9 7M5 10v10h14V10',
  );

  /// `idcard`
  static const ScannerIconData idcard = ScannerIconData(
    stroke: 'M5 5H19A2 2 0 0 1 21 7V17A2 2 0 0 1 19 19H5A2 2 0 0 1 3 17V7A2 2 0 0 1 5 5ZM7 11A2 2 0 1 0 11 11A2 2 0 1 0 7 11ZM6 16a3 3 0 0 1 6 0M14 10h4M14 14h4',
  );

  /// `image`
  static const ScannerIconData image = ScannerIconData(
    stroke: 'M6 4H18A3 3 0 0 1 21 7V17A3 3 0 0 1 18 20H6A3 3 0 0 1 3 17V7A3 3 0 0 1 6 4ZM7 10A2 2 0 1 0 11 10A2 2 0 1 0 7 10ZM21 16l-5-5-9 9',
  );

  /// `info`
  static const ScannerIconData info = ScannerIconData(
    stroke: 'M3 12A9 9 0 1 0 21 12A9 9 0 1 0 3 12ZM12 11v5M12 8v.5',
  );

  /// `key`
  static const ScannerIconData key = ScannerIconData(
    stroke: 'M4 15A4 4 0 1 0 12 15A4 4 0 1 0 4 15ZM11 12l9-9M16 7l3 3',
  );

  /// `keyboard`
  static const ScannerIconData keyboard = ScannerIconData(
    stroke: 'M5 6H19A2.5 2.5 0 0 1 21.5 8.5V15.5A2.5 2.5 0 0 1 19 18H5A2.5 2.5 0 0 1 2.5 15.5V8.5A2.5 2.5 0 0 1 5 6ZM6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10',
  );

  /// `lang`
  static const ScannerIconData lang = ScannerIconData(
    stroke: 'M3 5h10M8 3v2M5 5c0 4 3 7 7 8M11 5c0 3-3 7-7 8M13 21l4-9 4 9M14.5 18h5',
  );

  /// `laptop`
  static const ScannerIconData laptop = ScannerIconData(
    stroke: 'M5.5 5H18.5A1.5 1.5 0 0 1 20 6.5V14.5A1.5 1.5 0 0 1 18.5 16H5.5A1.5 1.5 0 0 1 4 14.5V6.5A1.5 1.5 0 0 1 5.5 5ZM2 19h20',
  );

  /// `link`
  static const ScannerIconData link = ScannerIconData(
    stroke: 'M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1',
  );

  /// `list`
  static const ScannerIconData list = ScannerIconData(
    stroke: 'M9 6h11M9 12h11M9 18h11M3.5 6A1 1 0 1 0 5.5 6A1 1 0 1 0 3.5 6ZM3.5 12A1 1 0 1 0 5.5 12A1 1 0 1 0 3.5 12ZM3.5 18A1 1 0 1 0 5.5 18A1 1 0 1 0 3.5 18Z',
  );

  /// `lock`
  static const ScannerIconData lock = ScannerIconData(
    stroke: 'M7 11H17A2 2 0 0 1 19 13V19A2 2 0 0 1 17 21H7A2 2 0 0 1 5 19V13A2 2 0 0 1 7 11ZM8 11V8a4 4 0 0 1 8 0v3',
  );

  /// `mail`
  static const ScannerIconData mail = ScannerIconData(
    stroke: 'M5 5H19A2 2 0 0 1 21 7V17A2 2 0 0 1 19 19H5A2 2 0 0 1 3 17V7A2 2 0 0 1 5 5ZM3 7l9 6 9-6',
  );

  /// `menubar`
  static const ScannerIconData menubar = ScannerIconData(
    stroke: 'M5.5 4H18.5A2.5 2.5 0 0 1 21 6.5V17.5A2.5 2.5 0 0 1 18.5 20H5.5A2.5 2.5 0 0 1 3 17.5V6.5A2.5 2.5 0 0 1 5.5 4ZM3 8.5h18',
  );

  /// `minus`
  static const ScannerIconData minus = ScannerIconData(stroke: 'M5 12h14');

  /// `more`
  static const ScannerIconData more = ScannerIconData(
    stroke: 'M3.7 12A1.3 1.3 0 1 0 6.3 12A1.3 1.3 0 1 0 3.7 12ZM10.7 12A1.3 1.3 0 1 0 13.3 12A1.3 1.3 0 1 0 10.7 12ZM17.7 12A1.3 1.3 0 1 0 20.3 12A1.3 1.3 0 1 0 17.7 12Z',
  );

  /// `msg`
  static const ScannerIconData msg = ScannerIconData(
    stroke: 'M4 5h16v11H8l-4 4z',
  );

  /// `new`
  static const ScannerIconData newIcon = ScannerIconData(
    stroke: 'M12 3l1.8 4.6 4.7 1.9-4.7 1.8L12 16l-1.8-4.7-4.7-1.8 4.7-1.9zM18.5 15l.8 2 2 .8-2 .8-.8 2-.8-2-2-.8 2-.8z',
  );

  /// `note`
  static const ScannerIconData note = ScannerIconData(
    stroke: 'M5 3h10l4 4v14H5zM9 12h6M9 16h4',
  );

  /// `okcircle`
  static const ScannerIconData okcircle = ScannerIconData(
    stroke:
        'M3.5 12A8.5 8.5 0 1 0 20.5 12A8.5 8.5 0 1 0 3.5 12ZM8 12.5l3 3 5-6',
  );

  /// `open`
  static const ScannerIconData open = ScannerIconData(
    stroke: 'M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5',
  );

  /// `palette`
  static const ScannerIconData palette = ScannerIconData(
    stroke: 'M12 3a9 9 0 1 0 0 18c1.2 0 1.7-1 1.2-1.9-.5-1-.1-2.1 1.1-2.1H17a4 4 0 0 0 4-4c0-5.5-4-10-9-10zM6.4 11.5A1.1 1.1 0 1 0 8.6 11.5A1.1 1.1 0 1 0 6.4 11.5ZM9.4 7.5A1.1 1.1 0 1 0 11.6 7.5A1.1 1.1 0 1 0 9.4 7.5ZM13.9 8A1.1 1.1 0 1 0 16.1 8A1.1 1.1 0 1 0 13.9 8Z',
  );

  /// `paste`
  static const ScannerIconData paste = ScannerIconData(
    stroke: 'M8 4H16A2 2 0 0 1 18 6V19A2 2 0 0 1 16 21H8A2 2 0 0 1 6 19V6A2 2 0 0 1 8 4ZM9.5 4V3h5v1M9 11h6M9 15h4',
  );

  /// `phone`
  static const ScannerIconData phone = ScannerIconData(
    stroke: 'M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2',
  );

  /// `photo`
  static const ScannerIconData photo = ScannerIconData(
    stroke: 'M5 4H19A2 2 0 0 1 21 6V18A2 2 0 0 1 19 20H5A2 2 0 0 1 3 18V6A2 2 0 0 1 5 4ZM3 16l5-5 4 4 3-3 6 6M14.5 9A1.5 1.5 0 1 0 17.5 9A1.5 1.5 0 1 0 14.5 9Z',
  );

  /// `pin`
  static const ScannerIconData pin = ScannerIconData(
    stroke: 'M12 21C12 21 5 14.8 5 9A7 7 0 0 1 19 9C19 14.8 12 21 12 21ZM9.5 9A2.5 2.5 0 1 0 14.5 9A2.5 2.5 0 1 0 9.5 9Z',
  );

  /// `plane`
  static const ScannerIconData plane = ScannerIconData(
    stroke: 'M21 15.5V14l-8-5V4a1.5 1.5 0 0 0-3 0v5l-8 5v1.5l8-2.5v4.5l-2 1.5V20l3.5-1 3.5 1v-1.5l-2-1.5V13z',
  );

  /// `plus`
  static const ScannerIconData plus = ScannerIconData(
    stroke: 'M12 5v14M5 12h14',
  );

  /// `power`
  static const ScannerIconData power = ScannerIconData(
    stroke: 'M12 3v8M6.3 6.8a8 8 0 1 0 11.4 0',
  );

  /// `printer`
  static const ScannerIconData printer = ScannerIconData(
    stroke: 'M7 8V3h10v5M5 8H19A2 2 0 0 1 21 10V15A2 2 0 0 1 19 17H5A2 2 0 0 1 3 15V10A2 2 0 0 1 5 8ZM7 14h10v7H7z',
  );

  /// `qr`
  static const ScannerIconData qr = ScannerIconData(
    stroke: 'M5 4H9A1 1 0 0 1 10 5V9A1 1 0 0 1 9 10H5A1 1 0 0 1 4 9V5A1 1 0 0 1 5 4ZM15 4H19A1 1 0 0 1 20 5V9A1 1 0 0 1 19 10H15A1 1 0 0 1 14 9V5A1 1 0 0 1 15 4ZM5 14H9A1 1 0 0 1 10 15V19A1 1 0 0 1 9 20H5A1 1 0 0 1 4 19V15A1 1 0 0 1 5 14ZM14 14h2v2h-2zM18 18h2v2h-2zM18 14h2M14 18h2',
  );

  /// `refresh`
  static const ScannerIconData refresh = ScannerIconData(
    stroke: 'M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5',
  );

  /// `scan`
  static const ScannerIconData scan = ScannerIconData(
    stroke: 'M4 9V6a2 2 0 0 1 2-2h3M15 4h3a2 2 0 0 1 2 2v3M20 15v3a2 2 0 0 1-2 2h-3M9 20H6a2 2 0 0 1-2-2v-3M7 12h10',
  );

  /// `search`
  static const ScannerIconData search = ScannerIconData(
    stroke: 'M4 11A7 7 0 1 0 18 11A7 7 0 1 0 4 11ZM20 20l-4-4',
  );

  /// `settings`
  static const ScannerIconData settings = ScannerIconData(
    stroke: 'M4 7h9M17 7h3M4 17h3M11 17h9M13 7A2 2 0 1 0 17 7A2 2 0 1 0 13 7ZM7 17A2 2 0 1 0 11 17A2 2 0 1 0 7 17Z',
  );

  /// `share`
  static const ScannerIconData share = ScannerIconData(
    stroke: 'M12 15V4M8 8l4-4 4 4M5 13v6a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-6',
  );

  /// `sheet`
  static const ScannerIconData sheet = ScannerIconData(
    stroke: 'M6 3H18A2 2 0 0 1 20 5V19A2 2 0 0 1 18 21H6A2 2 0 0 1 4 19V5A2 2 0 0 1 6 3ZM4 9h16M4 15h16M12 3v18',
  );

  /// `shield`
  static const ScannerIconData shield = ScannerIconData(
    stroke: 'M12 3l7 3v5c0 4.5-3 8.2-7 10-4-1.8-7-5.5-7-10V6zM9 12l2 2 4-4',
  );

  /// `sim`
  static const ScannerIconData sim = ScannerIconData(
    stroke: 'M6 3h8l4 4v14H6zM10 11H14A1 1 0 0 1 15 12V16A1 1 0 0 1 14 17H10A1 1 0 0 1 9 16V12A1 1 0 0 1 10 11Z',
  );

  /// `stack`
  static const ScannerIconData stack = ScannerIconData(
    stroke: 'M7 4h10M5 7.5h14M6 11H18A2.5 2.5 0 0 1 20.5 13.5V18A2.5 2.5 0 0 1 18 20.5H6A2.5 2.5 0 0 1 3.5 18V13.5A2.5 2.5 0 0 1 6 11Z',
  );

  /// `star`
  static const ScannerIconData star = ScannerIconData(
    stroke:
        'M12 4l2.4 5 5.4.7-4 3.8 1 5.4L12 16.3 7.2 18.9l1-5.4-4-3.8 5.4-.7z',
  );

  /// `star`, filled: a favourite.
  static const ScannerIconData starFilled = ScannerIconData(
    stroke:
        'M12 4l2.4 5 5.4.7-4 3.8 1 5.4L12 16.3 7.2 18.9l1-5.4-4-3.8 5.4-.7z',
    fill: 'M12 4l2.4 5 5.4.7-4 3.8 1 5.4L12 16.3 7.2 18.9l1-5.4-4-3.8 5.4-.7z',
  );

  /// `sun`
  static const ScannerIconData sun = ScannerIconData(
    stroke: 'M8.5 12A3.5 3.5 0 1 0 15.5 12A3.5 3.5 0 1 0 8.5 12ZM12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M5.6 18.4L7 17M17 7l1.4-1.4',
  );

  /// `table`
  static const ScannerIconData table = ScannerIconData(
    stroke: 'M5 4H19A2 2 0 0 1 21 6V18A2 2 0 0 1 19 20H5A2 2 0 0 1 3 18V6A2 2 0 0 1 5 4ZM3 10h18M9 4v16',
  );

  /// `tag`
  static const ScannerIconData tag = ScannerIconData(
    stroke:
        'M3 12V4h8l10 10-8 8zM6 8.5A1.5 1.5 0 1 0 9 8.5A1.5 1.5 0 1 0 6 8.5Z',
  );

  /// `text`
  static const ScannerIconData text = ScannerIconData(
    stroke: 'M5 6h14M5 11h14M5 16h9',
  );

  /// `torch`
  static const ScannerIconData torch = ScannerIconData(
    stroke: 'M8 3h8v3l-2 4v10a1 1 0 0 1-1 1h-2a1 1 0 0 1-1-1V10L8 6zM4 4l16 16',
  );

  /// `torch_on`
  static const ScannerIconData torchOn = ScannerIconData(
    stroke: 'M8 3h8v3l-2 4v10a1 1 0 0 1-1 1h-2a1 1 0 0 1-1-1V10L8 6zM12 13v2',
  );

  /// `trash`
  static const ScannerIconData trash = ScannerIconData(
    stroke: 'M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13',
  );

  /// `undo`
  static const ScannerIconData undo = ScannerIconData(
    stroke: 'M9 7L4 12l5 5M4 6h10a6 6 0 0 1 0 12h-2',
  );

  /// `unlock`
  static const ScannerIconData unlock = ScannerIconData(
    stroke: 'M7 11H17A2 2 0 0 1 19 13V19A2 2 0 0 1 17 21H7A2 2 0 0 1 5 19V13A2 2 0 0 1 7 11ZM8 11V8a4 4 0 0 1 7.5-2',
  );

  /// `upload`
  static const ScannerIconData upload = ScannerIconData(
    stroke: 'M12 15V4M7.5 8.5L12 4l4.5 4.5M5 14v4a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-4',
  );

  /// `user`
  static const ScannerIconData user = ScannerIconData(
    stroke: 'M8 8A4 4 0 1 0 16 8A4 4 0 1 0 8 8ZM4 21a8 8 0 0 1 16 0',
  );

  /// `vibrate`
  static const ScannerIconData vibrate = ScannerIconData(
    stroke: 'M10 3H14A2 2 0 0 1 16 5V19A2 2 0 0 1 14 21H10A2 2 0 0 1 8 19V5A2 2 0 0 1 10 3ZM4 8v8M20 8v8',
  );

  /// `volume`
  static const ScannerIconData volume = ScannerIconData(
    stroke:
        'M4 9v6h4l5 4V5L8 9H4zM16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12',
  );

  /// `wallet`
  static const ScannerIconData wallet = ScannerIconData(
    stroke: 'M3 7a2 2 0 0 1 2-2h13v4M5 7H19A2 2 0 0 1 21 9V18A2 2 0 0 1 19 20H5A2 2 0 0 1 3 18V9A2 2 0 0 1 5 7ZM16 13.5h2',
  );

  /// `warn`
  static const ScannerIconData warn = ScannerIconData(
    stroke: 'M12 4l9 16H3zM12 10v4M12 17v.5',
  );

  /// `webcam`
  static const ScannerIconData webcam = ScannerIconData(
    stroke: 'M5 6H14A2 2 0 0 1 16 8V16A2 2 0 0 1 14 18H5A2 2 0 0 1 3 16V8A2 2 0 0 1 5 6ZM16 10l5-3v10l-5-3',
  );

  /// `wifi`
  static const ScannerIconData wifi = ScannerIconData(
    stroke: 'M2 9a15 15 0 0 1 20 0M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M11 19A1 1 0 1 0 13 19A1 1 0 1 0 11 19Z',
  );

  /// `xcircle`
  static const ScannerIconData xcircle = ScannerIconData(
    stroke:
        'M3.5 12A8.5 8.5 0 1 0 20.5 12A8.5 8.5 0 1 0 3.5 12ZM9 9l6 6M15 9l-6 6',
  );

  /// `zip`
  static const ScannerIconData zip = ScannerIconData(
    stroke: 'M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8zM14 3v5h5M10 7h1M10 10h1M10 13h1',
  );

  /// `modules_square`
  static const ScannerIconData modulesSquare = ScannerIconData(
    fill: 'M3 3h5v5h-5ZM16 3h5v5h-5ZM9.5 9.5h5v5h-5ZM16 9.5h5v5h-5ZM3 16h5v5h-5ZM16 16h5v5h-5Z',
  );

  /// `modules_rounded`
  static const ScannerIconData modulesRounded = ScannerIconData(
    fill: 'M4.6 3H6.4A1.6 1.6 0 0 1 8 4.6V6.4A1.6 1.6 0 0 1 6.4 8H4.6A1.6 1.6 0 0 1 3 6.4V4.6A1.6 1.6 0 0 1 4.6 3ZM17.6 3H19.4A1.6 1.6 0 0 1 21 4.6V6.4A1.6 1.6 0 0 1 19.4 8H17.6A1.6 1.6 0 0 1 16 6.4V4.6A1.6 1.6 0 0 1 17.6 3ZM11.1 9.5H12.9A1.6 1.6 0 0 1 14.5 11.1V12.9A1.6 1.6 0 0 1 12.9 14.5H11.1A1.6 1.6 0 0 1 9.5 12.9V11.1A1.6 1.6 0 0 1 11.1 9.5ZM17.6 9.5H19.4A1.6 1.6 0 0 1 21 11.1V12.9A1.6 1.6 0 0 1 19.4 14.5H17.6A1.6 1.6 0 0 1 16 12.9V11.1A1.6 1.6 0 0 1 17.6 9.5ZM4.6 16H6.4A1.6 1.6 0 0 1 8 17.6V19.4A1.6 1.6 0 0 1 6.4 21H4.6A1.6 1.6 0 0 1 3 19.4V17.6A1.6 1.6 0 0 1 4.6 16ZM17.6 16H19.4A1.6 1.6 0 0 1 21 17.6V19.4A1.6 1.6 0 0 1 19.4 21H17.6A1.6 1.6 0 0 1 16 19.4V17.6A1.6 1.6 0 0 1 17.6 16Z',
  );

  /// `modules_dots`
  static const ScannerIconData modulesDots = ScannerIconData(
    fill: 'M3 5.5A2.5 2.5 0 1 0 8 5.5A2.5 2.5 0 1 0 3 5.5ZM16 5.5A2.5 2.5 0 1 0 21 5.5A2.5 2.5 0 1 0 16 5.5ZM9.5 12A2.5 2.5 0 1 0 14.5 12A2.5 2.5 0 1 0 9.5 12ZM16 12A2.5 2.5 0 1 0 21 12A2.5 2.5 0 1 0 16 12ZM3 18.5A2.5 2.5 0 1 0 8 18.5A2.5 2.5 0 1 0 3 18.5ZM16 18.5A2.5 2.5 0 1 0 21 18.5A2.5 2.5 0 1 0 16 18.5Z',
  );

  /// `eye_square`
  static const ScannerIconData eyeSquare = ScannerIconData(
    stroke: 'M4.5 4.5H19.5V19.5H4.5Z',
    fill: 'M9 9H15V15H9Z',
    strokeWidth: 3,
  );

  /// `eye_rounded`
  static const ScannerIconData eyeRounded = ScannerIconData(
    stroke: 'M9 4.5H15A4.5 4.5 0 0 1 19.5 9V15A4.5 4.5 0 0 1 15 19.5H9A4.5 4.5 0 0 1 4.5 15V9A4.5 4.5 0 0 1 9 4.5Z',
    fill: 'M10.6 9H13.4A1.6 1.6 0 0 1 15 10.6V13.4A1.6 1.6 0 0 1 13.4 15H10.6A1.6 1.6 0 0 1 9 13.4V10.6A1.6 1.6 0 0 1 10.6 9Z',
    strokeWidth: 3,
  );

  /// `eye_circle`
  static const ScannerIconData eyeCircle = ScannerIconData(
    stroke: 'M4.5 12A7.5 7.5 0 1 0 19.5 12A7.5 7.5 0 1 0 4.5 12Z',
    fill: 'M9 12A3 3 0 1 0 15 12A3 3 0 1 0 9 12Z',
    strokeWidth: 3,
  );

  /// `logo`
  static const ScannerIconData logo = ScannerIconData(
    stroke: 'M6 3H18A3 3 0 0 1 21 6V18A3 3 0 0 1 18 21H6A3 3 0 0 1 3 18V6A3 3 0 0 1 6 3ZM8.5 12A3.5 3.5 0 1 0 15.5 12A3.5 3.5 0 1 0 8.5 12Z',
  );

  /// `frame`
  static const ScannerIconData frame = ScannerIconData(
    stroke: 'M6 2H18A2 2 0 0 1 20 4V20A2 2 0 0 1 18 22H6A2 2 0 0 1 4 20V4A2 2 0 0 1 6 2ZM8 5.5H16V13.5H8ZM8.5 18H15.5',
  );

  /// Every icon by its canvas name.
  static const Map<String, ScannerIconData> all = <String, ScannerIconData>{
    'area': area,
    'back': back,
    'barcode': barcode,
    'binary': binary,
    'book': book,
    'box': box,
    'calendar': calendar,
    'camera': camera,
    'camera_off': cameraOff,
    'car': car,
    'card': card,
    'check': check,
    'chev': chev,
    'chev_down': chevDown,
    'close': close,
    'cloud': cloud,
    'code': code,
    'coin': coin,
    'copy': copy,
    'create': create,
    'device': device,
    'download': download,
    'eye': eye,
    'eye_off': eyeOff,
    'faceid': faceid,
    'file': file,
    'filter': filter,
    'fingerprint': fingerprint,
    'focus': focus,
    'folder': folder,
    'globe': globe,
    'hash': hash,
    'heart': heart,
    'history': history,
    'home': home,
    'idcard': idcard,
    'image': image,
    'info': info,
    'key': key,
    'keyboard': keyboard,
    'lang': lang,
    'laptop': laptop,
    'link': link,
    'list': list,
    'lock': lock,
    'mail': mail,
    'menubar': menubar,
    'minus': minus,
    'more': more,
    'msg': msg,
    'new': newIcon,
    'note': note,
    'okcircle': okcircle,
    'open': open,
    'palette': palette,
    'paste': paste,
    'phone': phone,
    'photo': photo,
    'pin': pin,
    'plane': plane,
    'plus': plus,
    'power': power,
    'printer': printer,
    'qr': qr,
    'refresh': refresh,
    'scan': scan,
    'search': search,
    'settings': settings,
    'share': share,
    'sheet': sheet,
    'shield': shield,
    'sim': sim,
    'stack': stack,
    'star': star,
    'star_filled': starFilled,
    'sun': sun,
    'table': table,
    'tag': tag,
    'text': text,
    'torch': torch,
    'torch_on': torchOn,
    'trash': trash,
    'undo': undo,
    'unlock': unlock,
    'upload': upload,
    'user': user,
    'vibrate': vibrate,
    'volume': volume,
    'wallet': wallet,
    'warn': warn,
    'webcam': webcam,
    'wifi': wifi,
    'xcircle': xcircle,
    'zip': zip,
    'modules_square': modulesSquare,
    'modules_rounded': modulesRounded,
    'modules_dots': modulesDots,
    'eye_square': eyeSquare,
    'eye_rounded': eyeRounded,
    'eye_circle': eyeCircle,
    'logo': logo,
    'frame': frame,
  };
}
