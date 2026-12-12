import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// From this width the app shows the side bar instead of the tab bar, and a
/// list next to its page.
const double wideLayoutMinWidth = 840;

/// Under this height a window wider than tall is a phone in landscape: no
/// room for a tab bar under the page, so it gets the side rail too.
const double phoneLandscapeMaxHeight = 500;

/// Under this height a window is short: pages keep their headers small, and
/// a window from [shortWideMinWidth] wide and wider than tall has the rail.
const double shortLayoutMaxHeight = 640;

/// From this width a short window wider than tall (a small desktop window)
/// has the rail instead of the tab bar.
const double shortWideMinWidth = 640;

/// From this width the side bar has its names; under it, a rail of icons.
const double fullSideBarMinWidth = 1000;

/// Whether the window has a side bar (or a rail) instead of the tab bar: a
/// tablet or a desktop window from [wideLayoutMinWidth]; a phone in
/// landscape, which is too short for a bar at the bottom (a Pixel 4a is
/// 851 × 393, an iPhone 16 Pro 874 × 402, an iPhone SE 667 × 375); and a
/// short desktop window wider than tall.
bool isWideLayout(BuildContext context) {
  final Size size = MediaQuery.sizeOf(context);
  return size.width >= wideLayoutMinWidth ||
      (size.width > size.height &&
          (size.height < phoneLandscapeMaxHeight ||
              (size.height < shortLayoutMaxHeight &&
                  size.width >= shortWideMinWidth)));
}

/// Whether the window is short, as a phone in landscape or a small
/// desktop window: pages keep their headers small and put what matters
/// side by side, not under each other.
bool isShortLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).height < shortLayoutMaxHeight;

/// Whether the side bar is a rail of icons only: a wide window not wide
/// enough for the names, such as a phone in landscape.
bool isCompactSideBar(BuildContext context) =>
    isWideLayout(context) &&
    MediaQuery.sizeOf(context).width < fullSideBarMinWidth;

/// The space at the sides of a page: more in a large window, as on a
/// phone in a short one.
double pageSide(BuildContext context) =>
    isWideLayout(context) && !isShortLayout(context) ? 40 : 20;

/// The widest a single column of a result is: wider, a phone in landscape
/// or a tablet would stretch its rows across the screen.
const double readableMaxWidth = 560;

/// The space at each side of a column [width] wide that keeps its content
/// at most [readableMaxWidth], and at least [min] from the edges.
double readableSide(double width, double min) =>
    math.max(min, (width - readableMaxWidth) / 2);
