import 'package:material_ui/material_ui.dart';

/// From this width the app shows the side bar instead of the tab bar, and a
/// list next to its page.
const double wideLayoutMinWidth = 840;

/// Whether the window is wide enough for the side bar.
bool isWideLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideLayoutMinWidth;
