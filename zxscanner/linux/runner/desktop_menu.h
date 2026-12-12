#ifndef RUNNER_DESKTOP_MENU_H_
#define RUNNER_DESKTOP_MENU_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// The tray icon with its menu (AppIndicator, where the app was built with
// it), the system-wide keys Ctrl+Alt+S and Ctrl+Alt+V (X11 only) and the
// notification after a scan from them (board ZxsOsTray); Icon in the tray
// and Open at login (board ZxsSettingsDesktop). The app's Dart side
// (lib/platform/desktop_menu.dart, lib/platform/login_item.dart) gives the
// texts and the recent codes, and does the scans, over the channel
// `zxscanner/desktop`.
//
// While the icon is in the tray, closing the window hides it and the app
// keeps running there; Quit ends it.
G_DECLARE_FINAL_TYPE(DesktopMenu, desktop_menu, ZXS, DESKTOP_MENU, GObject)

// A menu for |window|, which it brings to the front. |at_login|: the app was
// started at login (`--autostart`) and |window| is not shown yet; the menu
// shows it when the tray icon is off.
DesktopMenu* desktop_menu_new(FlBinaryMessenger* messenger, GtkWindow* window,
                              gboolean at_login);

// Whether |arguments| (NULL-terminated) hold `--autostart`.
gboolean desktop_menu_at_login(gchar** arguments);

#endif  // RUNNER_DESKTOP_MENU_H_
