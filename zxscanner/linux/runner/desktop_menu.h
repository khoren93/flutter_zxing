#ifndef RUNNER_DESKTOP_MENU_H_
#define RUNNER_DESKTOP_MENU_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// The tray icon with its menu (AppIndicator, where the app was built with
// it), the system-wide keys Ctrl+Alt+S and Ctrl+Alt+V (X11 only) and the
// notification after a scan from them (board ZxsOsTray). The app's Dart
// side (lib/platform/desktop_menu.dart) gives the texts and the recent
// codes, and does the scans, over the channel `zxscanner/desktop`.
G_DECLARE_FINAL_TYPE(DesktopMenu, desktop_menu, ZXS, DESKTOP_MENU, GObject)

// A menu for |window|, which it brings to the front.
DesktopMenu* desktop_menu_new(FlBinaryMessenger* messenger, GtkWindow* window);

#endif  // RUNNER_DESKTOP_MENU_H_
