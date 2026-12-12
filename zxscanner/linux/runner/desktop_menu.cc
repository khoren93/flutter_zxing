#include "desktop_menu.h"

#include <glib/gstdio.h>

#include <cstring>

#if defined(HAVE_AYATANA_APPINDICATOR)
#include <libayatana-appindicator/app-indicator.h>
#define HAVE_INDICATOR 1
#elif defined(HAVE_APPINDICATOR)
#include <libappindicator/app-indicator.h>
#define HAVE_INDICATOR 1
#endif

#ifdef HAVE_X11
#include <X11/Xlib.h>
#include <X11/keysym.h>
#include <gdk/gdkx.h>
#endif

// The app's mark for the tray and the notifications: the scanner frame and
// the Z, on a dark tile that reads on light and dark panels alike.
static const char kIconSvg[] =
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 100 100\">"
    "<rect width=\"100\" height=\"100\" rx=\"24\" fill=\"#1a1e25\"/>"
    "<path d=\"M24 40V32a8 8 0 0 1 8-8h8M60 24h8a8 8 0 0 1 8 8v8M76 60v8a8 8 "
    "0 0 1-8 8h-8M40 76h-8a8 8 0 0 1-8-8v-8\" fill=\"none\" stroke=\"#ffffff\" "
    "stroke-width=\"6\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
    "<path d=\"M37 37H63L37 63H63\" fill=\"none\" stroke=\"#2ee6b5\" "
    "stroke-width=\"7.5\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
    "</svg>";
static const char kIconName[] = "zxscanner-tray";

struct _DesktopMenu {
  GObject parent_instance;

  FlMethodChannel* channel;
  // Not owned: the menu goes with the window.
  GtkWindow* window;
  // The menu's texts in the app's language, by key.
  GHashTable* texts;
  // The recent codes, newest first: the titles shown and the texts copied.
  GPtrArray* recent_titles;
  GPtrArray* recent_texts;
  // My codes, in their order: the titles shown and the ids opened.
  GPtrArray* mine_titles;
  GPtrArray* mine_ids;
  gboolean shown;
  gboolean keys;
  // Icon in the tray, as the Dart side last sent it.
  gboolean icon_on;
  // Started at login: the window waits for `show`.
  gboolean start_hidden;
  gchar* icon_dir;
  gchar* icon_path;
#ifdef HAVE_INDICATOR
  AppIndicator* indicator;
#endif
#ifdef HAVE_X11
  GdkWindow* root;
  KeyCode scan_area_key;
  KeyCode clipboard_key;
#endif
  // Notifications go over D-Bus (org.freedesktop.Notifications).
  GDBusConnection* bus;
  guint action_signal;
  guint closed_signal;
  // The code each notification opens, by the notification's id.
  GHashTable* notes;
};

G_DEFINE_TYPE(DesktopMenu, desktop_menu, G_TYPE_OBJECT)

static const gchar* text(DesktopMenu* self, const gchar* key) {
  const gchar* value =
      static_cast<const gchar*>(g_hash_table_lookup(self->texts, key));
  return value != nullptr ? value : key;
}

static const gchar* string_at(FlValue* map, const gchar* key) {
  if (map == nullptr || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return nullptr;
  }
  FlValue* value = fl_value_lookup_string(map, key);
  return value != nullptr && fl_value_get_type(value) == FL_VALUE_TYPE_STRING
             ? fl_value_get_string(value)
             : nullptr;
}

// Wayland lets no app take keys over other apps. (Unused when built with
// neither X11 nor AppIndicator, as command() below.)
G_GNUC_UNUSED static gboolean on_x11() {
  GdkDisplay* display = gdk_display_get_default();
  return display != nullptr &&
         g_strcmp0(G_OBJECT_TYPE_NAME(display), "GdkX11Display") == 0;
}

G_GNUC_UNUSED static void command(DesktopMenu* self, const gchar* name) {
  g_autoptr(FlValue) args = fl_value_new_string(name);
  fl_method_channel_invoke_method(self->channel, "command", args, nullptr,
                                  nullptr, nullptr);
}

static void open_window(DesktopMenu* self) {
  gtk_window_present(self->window);
}

// The icon is written to the user's cache, where the tray and the
// notifications can read it.
static void write_icon(DesktopMenu* self) {
  g_autofree gchar* dir =
      g_build_filename(g_get_user_cache_dir(), APPLICATION_ID, nullptr);
  if (g_mkdir_with_parents(dir, 0700) != 0) {
    return;
  }
  g_autofree gchar* name = g_strconcat(kIconName, ".svg", nullptr);
  g_autofree gchar* path = g_build_filename(dir, name, nullptr);
  if (g_file_set_contents(path, kIconSvg, -1, nullptr)) {
    self->icon_dir = g_steal_pointer(&dir);
    self->icon_path = g_steal_pointer(&path);
  }
}

// System-wide keys -----------------------------------------------------------

#ifdef HAVE_X11
// Caps Lock and Num Lock change the modifiers: each mix is grabbed.
static const unsigned int kLockMasks[] = {0, LockMask, Mod2Mask,
                                          LockMask | Mod2Mask};
static const unsigned int kKeyMask = ControlMask | Mod1Mask;

static GdkFilterReturn key_filter(GdkXEvent* native, GdkEvent* event,
                                  gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  XEvent* x_event = static_cast<XEvent*>(native);
  if (x_event->type != KeyPress ||
      (x_event->xkey.state & (kKeyMask | ShiftMask | Mod4Mask)) != kKeyMask) {
    return GDK_FILTER_CONTINUE;
  }
  const unsigned int key = x_event->xkey.keycode;
  if (key == static_cast<unsigned int>(self->scan_area_key)) {
    command(self, "screenArea");
    return GDK_FILTER_REMOVE;
  }
  if (key == static_cast<unsigned int>(self->clipboard_key)) {
    command(self, "clipboard");
    return GDK_FILTER_REMOVE;
  }
  return GDK_FILTER_CONTINUE;
}

static void grab(Display* x_display, KeyCode key, gboolean on) {
  const Window root = DefaultRootWindow(x_display);
  for (const unsigned int lock : kLockMasks) {
    if (on) {
      XGrabKey(x_display, key, kKeyMask | lock, root, False, GrabModeAsync,
               GrabModeAsync);
    } else {
      XUngrabKey(x_display, key, kKeyMask | lock, root);
    }
  }
}

// Ctrl+Alt+S and Ctrl+Alt+V over any app; none if another app holds one.
static void grab_keys(DesktopMenu* self) {
  if (!on_x11()) {
    return;
  }
  GdkDisplay* display = gdk_display_get_default();
  Display* x_display = GDK_DISPLAY_XDISPLAY(display);
  self->scan_area_key = XKeysymToKeycode(x_display, XK_s);
  self->clipboard_key = XKeysymToKeycode(x_display, XK_v);
  if (self->scan_area_key == 0 || self->clipboard_key == 0) {
    return;
  }
  gdk_x11_display_error_trap_push(display);
  grab(x_display, self->scan_area_key, TRUE);
  grab(x_display, self->clipboard_key, TRUE);
  if (gdk_x11_display_error_trap_pop(display) != 0) {
    gdk_x11_display_error_trap_push(display);
    grab(x_display, self->scan_area_key, FALSE);
    grab(x_display, self->clipboard_key, FALSE);
    gdk_x11_display_error_trap_pop_ignored(display);
    return;
  }
  self->root = gdk_get_default_root_window();
  gdk_window_add_filter(self->root, key_filter, self);
  self->keys = TRUE;
}

static void ungrab_keys(DesktopMenu* self) {
  if (!self->keys) {
    return;
  }
  GdkDisplay* display = gdk_display_get_default();
  gdk_window_remove_filter(self->root, key_filter, self);
  gdk_x11_display_error_trap_push(display);
  grab(GDK_DISPLAY_XDISPLAY(display), self->scan_area_key, FALSE);
  grab(GDK_DISPLAY_XDISPLAY(display), self->clipboard_key, FALSE);
  gdk_x11_display_error_trap_pop_ignored(display);
  self->keys = FALSE;
}
#else
static void grab_keys(DesktopMenu* self) {}
static void ungrab_keys(DesktopMenu* self) {}
#endif

// The tray ---------------------------------------------------------------

#ifdef HAVE_INDICATOR
// Longer titles of recent codes are cut, so the menu stays narrow.
static const glong kTitleLength = 48;

static void scan_area_cb(GtkMenuItem* item, gpointer user_data) {
  command(ZXS_DESKTOP_MENU(user_data), "screenArea");
}

static void clipboard_cb(GtkMenuItem* item, gpointer user_data) {
  command(ZXS_DESKTOP_MENU(user_data), "clipboard");
}

static void webcam_cb(GtkMenuItem* item, gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  open_window(self);
  command(self, "webcam");
}

static void open_cb(GtkMenuItem* item, gpointer user_data) {
  open_window(ZXS_DESKTOP_MENU(user_data));
}

static void settings_cb(GtkMenuItem* item, gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  open_window(self);
  command(self, "settings");
}

// The window and this menu go when the main loop ends, after this call.
static void quit_cb(GtkMenuItem* item, gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  GtkApplication* application = gtk_window_get_application(self->window);
  if (application != nullptr) {
    g_application_quit(G_APPLICATION(application));
  }
}

// On Wayland an app without focus may not set the clipboard: wl-copy can.
static void copy_recent_cb(GtkMenuItem* item, gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  const guint index =
      GPOINTER_TO_UINT(g_object_get_data(G_OBJECT(item), "zxs-index"));
  if (index >= self->recent_texts->len) {
    return;
  }
  const gchar* value =
      static_cast<const gchar*>(g_ptr_array_index(self->recent_texts, index));
  g_autofree gchar* wl_copy = g_find_program_in_path("wl-copy");
  if (!on_x11() && wl_copy != nullptr) {
    const gchar* argv[] = {wl_copy, "--", value, nullptr};
    g_spawn_async(nullptr, const_cast<gchar**>(argv), nullptr,
                  G_SPAWN_DEFAULT, nullptr, nullptr, nullptr, nullptr);
    return;
  }
  gtk_clipboard_set_text(gtk_clipboard_get(GDK_SELECTION_CLIPBOARD), value,
                         -1);
}

// Opens one of My codes full screen in the window.
static void open_mine_cb(GtkMenuItem* item, gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  const guint index =
      GPOINTER_TO_UINT(g_object_get_data(G_OBJECT(item), "zxs-index"));
  if (index >= self->mine_ids->len) {
    return;
  }
  open_window(self);
  g_autoptr(FlValue) args = fl_value_new_string(
      static_cast<const gchar*>(g_ptr_array_index(self->mine_ids, index)));
  fl_method_channel_invoke_method(self->channel, "openMine", args, nullptr,
                                  nullptr, nullptr);
}

// [title] cut to kTitleLength, on one line.
static gchar* menu_title(const gchar* title) {
  g_autofree gchar* start = g_utf8_substring(title, 0, kTitleLength - 1);
  gchar* label = g_utf8_strlen(title, -1) > kTitleLength
                     ? g_strconcat(start, "\xe2\x80\xa6", nullptr)
                     : g_strdup(title);
  g_strdelimit(label, "\r\n\t", ' ');
  return label;
}

static GtkWidget* add_item(GtkWidget* menu, const gchar* label,
                           GCallback callback, gpointer user_data) {
  GtkWidget* item = gtk_menu_item_new_with_label(label);
  if (callback != nullptr) {
    g_signal_connect(item, "activate", callback, user_data);
  } else {
    gtk_widget_set_sensitive(item, FALSE);
  }
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), item);
  return item;
}

static void add_separator(GtkWidget* menu) {
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), gtk_separator_menu_item_new());
}

// Shown beside the item, as the tray draws it.
static void add_keys(GtkWidget* item, GtkAccelGroup* accel, guint key) {
  gtk_widget_add_accelerator(
      item, "activate", accel, key,
      static_cast<GdkModifierType>(GDK_CONTROL_MASK | GDK_MOD1_MASK),
      GTK_ACCEL_VISIBLE);
}

static void rebuild(DesktopMenu* self) {
  if (self->indicator == nullptr) {
    return;
  }
  GtkWidget* menu = gtk_menu_new();
  GtkAccelGroup* accel = gtk_accel_group_new();
  gtk_menu_set_accel_group(GTK_MENU(menu), accel);
  g_object_unref(accel);

  GtkWidget* scan_area = add_item(menu, text(self, "scanArea"),
                                  G_CALLBACK(scan_area_cb), self);
  GtkWidget* clipboard = add_item(menu, text(self, "readClipboard"),
                                  G_CALLBACK(clipboard_cb), self);
  if (self->keys) {
    add_keys(scan_area, accel, GDK_KEY_s);
    add_keys(clipboard, accel, GDK_KEY_v);
  }
  add_item(menu, text(self, "webcam"), G_CALLBACK(webcam_cb), self);
  if (!self->keys && !on_x11() &&
      g_hash_table_contains(self->texts, "noKeys")) {
    add_item(menu, text(self, "noKeys"), nullptr, nullptr);
  }
  if (self->recent_titles->len > 0) {
    add_separator(menu);
    add_item(menu, text(self, "recent"), nullptr, nullptr);
    for (guint i = 0; i < self->recent_titles->len; i++) {
      g_autofree gchar* label = menu_title(static_cast<const gchar*>(
          g_ptr_array_index(self->recent_titles, i)));
      GtkWidget* item =
          add_item(menu, label, G_CALLBACK(copy_recent_cb), self);
      g_object_set_data(G_OBJECT(item), "zxs-index", GUINT_TO_POINTER(i));
    }
  }
  add_separator(menu);
  if (self->mine_titles->len > 0) {
    GtkWidget* codes = gtk_menu_new();
    for (guint i = 0; i < self->mine_titles->len; i++) {
      g_autofree gchar* label = menu_title(
          static_cast<const gchar*>(g_ptr_array_index(self->mine_titles, i)));
      GtkWidget* item = add_item(codes, label, G_CALLBACK(open_mine_cb), self);
      g_object_set_data(G_OBJECT(item), "zxs-index", GUINT_TO_POINTER(i));
    }
    GtkWidget* item = add_item(menu, text(self, "myCodes"), nullptr, nullptr);
    gtk_widget_set_sensitive(item, TRUE);
    gtk_widget_show_all(codes);
    gtk_menu_item_set_submenu(GTK_MENU_ITEM(item), codes);
  }
  add_item(menu, text(self, "open"), G_CALLBACK(open_cb), self);
  add_item(menu, text(self, "settings"), G_CALLBACK(settings_cb), self);
  add_separator(menu);
  add_item(menu, text(self, "quit"), G_CALLBACK(quit_cb), self);
  gtk_widget_show_all(menu);
  app_indicator_set_menu(self->indicator, GTK_MENU(menu));
}

// AppIndicator shows in the tray of KDE, Xfce, Cinnamon, MATE and others,
// and in GNOME's top bar with the AppIndicator extension (on by default in
// Ubuntu).
static void add_indicator(DesktopMenu* self) {
  self->indicator = app_indicator_new_with_path(
      APPLICATION_ID, self->icon_path != nullptr ? kIconName : "camera-photo",
      APP_INDICATOR_CATEGORY_APPLICATION_STATUS,
      self->icon_dir != nullptr ? self->icon_dir : "");
  app_indicator_set_title(self->indicator, "ZXScanner");
}

// The icon shows while Icon in the tray is on; off, it is passive (hidden).
static void place_icon(DesktopMenu* self) {
  if (self->indicator != nullptr) {
    app_indicator_set_status(self->indicator,
                             self->icon_on ? APP_INDICATOR_STATUS_ACTIVE
                                           : APP_INDICATOR_STATUS_PASSIVE);
  }
}

static gboolean icon_shown(DesktopMenu* self) {
  return self->indicator != nullptr && self->icon_on;
}
#else
static void rebuild(DesktopMenu* self) {}
static void place_icon(DesktopMenu* self) {}
static gboolean icon_shown(DesktopMenu* self) { return FALSE; }
#endif

// Closing the window while the icon is in the tray hides it: the app keeps
// running there. Quit ends the app without this.
static gboolean delete_cb(GtkWidget* widget, GdkEvent* event,
                          gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  if (!icon_shown(self)) {
    return FALSE;
  }
  gtk_widget_hide(widget);
  return TRUE;
}

// Open at login ------------------------------------------------------------

static gboolean in_flatpak() {
  return g_file_test("/.flatpak-info", G_FILE_TEST_EXISTS);
}

// The XDG autostart entry. In a Snap this is the snap's own config folder,
// which snapd reads for the app's `autostart` (snapcraft.yaml); in a
// Flatpak it is the sandbox's, kept only to remember the choice: the
// Background portal makes the entry the desktop reads.
static gchar* autostart_path() {
  return g_build_filename(g_get_user_config_dir(), "autostart",
                          APPLICATION_ID ".desktop", nullptr);
}

// Asks the Background portal to start the app at login, or not.
static void request_background(DesktopMenu* self, gboolean on) {
  if (self->bus == nullptr) {
    return;
  }
  GVariantBuilder options;
  g_variant_builder_init(&options, G_VARIANT_TYPE("a{sv}"));
  g_variant_builder_add(&options, "{sv}", "reason",
                        g_variant_new_string("Open at login"));
  g_variant_builder_add(&options, "{sv}", "autostart",
                        g_variant_new_boolean(on));
  const gchar* command[] = {"zxscanner", "--autostart", nullptr};
  g_variant_builder_add(&options, "{sv}", "commandline",
                        g_variant_new_strv(command, -1));
  g_dbus_connection_call(
      self->bus, "org.freedesktop.portal.Desktop",
      "/org/freedesktop/portal/desktop", "org.freedesktop.portal.Background",
      "RequestBackground", g_variant_new("(sa{sv})", "", &options), nullptr,
      G_DBUS_CALL_FLAGS_NONE, -1, nullptr, nullptr, nullptr);
}

static gboolean runs_at_login() {
  g_autofree gchar* path = autostart_path();
  return g_file_test(path, G_FILE_TEST_EXISTS);
}

static void set_runs_at_login(DesktopMenu* self, gboolean on) {
  g_autofree gchar* path = autostart_path();
  if (in_flatpak()) {
    request_background(self, on);
  }
  if (!on) {
    g_remove(path);
    return;
  }
  g_autofree gchar* exec = nullptr;
  if (in_flatpak() || g_getenv("SNAP") != nullptr) {
    exec = g_strdup("zxscanner --autostart");
  } else {
    g_autofree gchar* program = g_file_read_link("/proc/self/exe", nullptr);
    if (program == nullptr) {
      return;
    }
    // Quoted as the Desktop Entry spec asks; its backslash is itself
    // written twice in the file.
    GString* quoted = g_string_new("\"");
    for (const gchar* c = program; *c != '\0'; c++) {
      if (*c == '\\') {
        g_string_append(quoted, "\\\\\\\\");
      } else if (strchr("\"`$", *c) != nullptr) {
        g_string_append(quoted, "\\\\");
        g_string_append_c(quoted, *c);
      } else {
        g_string_append_c(quoted, *c);
      }
    }
    g_string_append(quoted, "\" --autostart");
    exec = g_string_free(quoted, FALSE);
  }
  g_autofree gchar* dir = g_path_get_dirname(path);
  g_mkdir_with_parents(dir, 0700);
  g_autofree gchar* entry = g_strdup_printf(
      "[Desktop Entry]\n"
      "Type=Application\n"
      "Name=ZXScanner\n"
      "Icon=" APPLICATION_ID "\n"
      "Exec=%s\n"
      "Terminal=false\n"
      "X-GNOME-Autostart-enabled=true\n",
      exec);
  g_file_set_contents(path, entry, -1, nullptr);
}

static FlValue* login_status() {
  FlValue* status = fl_value_new_map();
  fl_value_set_string_take(status, "available", fl_value_new_bool(TRUE));
  fl_value_set_string_take(status, "state",
                           fl_value_new_string(runs_at_login() ? "on" : "off"));
  return status;
}

// Notifications ------------------------------------------------------------

typedef struct {
  DesktopMenu* self;
  gchar* code_id;
} Note;

static void note_sent_cb(GObject* source, GAsyncResult* result,
                         gpointer user_data) {
  Note* note = static_cast<Note*>(user_data);
  g_autoptr(GVariant) reply = g_dbus_connection_call_finish(
      G_DBUS_CONNECTION(source), result, nullptr);
  if (reply != nullptr && note->self->notes != nullptr) {
    guint32 id = 0;
    g_variant_get(reply, "(u)", &id);
    g_hash_table_insert(note->self->notes, GUINT_TO_POINTER(id),
                        g_steal_pointer(&note->code_id));
  }
  g_free(note->code_id);
  g_object_unref(note->self);
  g_free(note);
}

// A click on a notification opens its code.
static void action_cb(GDBusConnection* bus, const gchar* sender,
                      const gchar* path, const gchar* interface,
                      const gchar* signal, GVariant* parameters,
                      gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  guint32 id = 0;
  const gchar* action = nullptr;
  g_variant_get(parameters, "(u&s)", &id, &action);
  const gchar* code_id = static_cast<const gchar*>(
      g_hash_table_lookup(self->notes, GUINT_TO_POINTER(id)));
  if (code_id == nullptr || g_strcmp0(action, "default") != 0) {
    return;
  }
  open_window(self);
  g_autoptr(FlValue) args = fl_value_new_string(code_id);
  fl_method_channel_invoke_method(self->channel, "open", args, nullptr,
                                  nullptr, nullptr);
}

static void closed_cb(GDBusConnection* bus, const gchar* sender,
                      const gchar* path, const gchar* interface,
                      const gchar* signal, GVariant* parameters,
                      gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  guint32 id = 0;
  guint32 reason = 0;
  g_variant_get(parameters, "(uu)", &id, &reason);
  g_hash_table_remove(self->notes, GUINT_TO_POINTER(id));
}

static void notify(DesktopMenu* self, const gchar* title, const gchar* body,
                   const gchar* code_id) {
  if (self->bus == nullptr) {
    return;
  }
  GVariantBuilder actions;
  g_variant_builder_init(&actions, G_VARIANT_TYPE("as"));
  if (code_id != nullptr) {
    g_variant_builder_add(&actions, "s", "default");
    g_variant_builder_add(&actions, "s", text(self, "open"));
  }
  GVariantBuilder hints;
  g_variant_builder_init(&hints, G_VARIANT_TYPE("a{sv}"));
  g_variant_builder_add(&hints, "{sv}", "desktop-entry",
                        g_variant_new_string(APPLICATION_ID));
  Note* note = g_new0(Note, 1);
  note->self = ZXS_DESKTOP_MENU(g_object_ref(self));
  note->code_id = g_strdup(code_id);
  g_dbus_connection_call(
      self->bus, "org.freedesktop.Notifications",
      "/org/freedesktop/Notifications", "org.freedesktop.Notifications",
      "Notify",
      g_variant_new("(susssasa{sv}i)", "ZXScanner", 0u,
                    self->icon_path != nullptr ? self->icon_path : "",
                    title != nullptr ? title : "", body != nullptr ? body : "",
                    &actions, &hints, -1),
      G_VARIANT_TYPE("(u)"), G_DBUS_CALL_FLAGS_NONE, -1, nullptr, note_sent_cb,
      note);
}

// The channel --------------------------------------------------------------

static void show(DesktopMenu* self, FlValue* args) {
  g_hash_table_remove_all(self->texts);
  if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP) {
    for (size_t i = 0; i < fl_value_get_length(args); i++) {
      FlValue* key = fl_value_get_map_key(args, i);
      FlValue* value = fl_value_get_map_value(args, i);
      if (fl_value_get_type(key) == FL_VALUE_TYPE_STRING &&
          fl_value_get_type(value) == FL_VALUE_TYPE_STRING) {
        g_hash_table_insert(self->texts, g_strdup(fl_value_get_string(key)),
                            g_strdup(fl_value_get_string(value)));
      }
    }
  }
  if (!self->shown) {
    self->shown = TRUE;
    grab_keys(self);
#ifdef HAVE_INDICATOR
    add_indicator(self);
#endif
  }
  place_icon(self);
  rebuild(self);
  if (self->start_hidden) {
    // Started at login: with no icon to open it from, the window shows.
    self->start_hidden = FALSE;
    if (!icon_shown(self)) {
      gtk_widget_show(GTK_WIDGET(self->window));
    }
  }
}

static void set_recent(DesktopMenu* self, FlValue* args) {
  g_ptr_array_set_size(self->recent_titles, 0);
  g_ptr_array_set_size(self->recent_texts, 0);
  if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_LIST) {
    for (size_t i = 0; i < fl_value_get_length(args); i++) {
      FlValue* code = fl_value_get_list_value(args, i);
      const gchar* title = string_at(code, "title");
      const gchar* value = string_at(code, "text");
      g_ptr_array_add(self->recent_titles, g_strdup(title ? title : ""));
      g_ptr_array_add(self->recent_texts, g_strdup(value ? value : ""));
    }
  }
  rebuild(self);
}

static void set_mine(DesktopMenu* self, FlValue* args) {
  g_ptr_array_set_size(self->mine_titles, 0);
  g_ptr_array_set_size(self->mine_ids, 0);
  if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_LIST) {
    for (size_t i = 0; i < fl_value_get_length(args); i++) {
      FlValue* code = fl_value_get_list_value(args, i);
      const gchar* title = string_at(code, "title");
      const gchar* id = string_at(code, "id");
      g_ptr_array_add(self->mine_titles, g_strdup(title ? title : ""));
      g_ptr_array_add(self->mine_ids, g_strdup(id ? id : ""));
    }
  }
  rebuild(self);
}

static void method_call_cb(FlMethodChannel* channel, FlMethodCall* call,
                           gpointer user_data) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(user_data);
  const gchar* method = fl_method_call_get_name(call);
  FlValue* args = fl_method_call_get_args(call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (strcmp(method, "show") == 0) {
    show(self, args);
    g_autoptr(FlValue) reply = fl_value_new_map();
#ifdef HAVE_INDICATOR
    const gboolean tray = self->indicator != nullptr;
#else
    const gboolean tray = FALSE;
#endif
    fl_value_set_string_take(reply, "tray", fl_value_new_bool(tray));
    fl_value_set_string_take(reply, "keys", fl_value_new_bool(self->keys));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(reply));
  } else if (strcmp(method, "icon") == 0) {
    if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_BOOL) {
      self->icon_on = fl_value_get_bool(args);
    }
    place_icon(self);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (strcmp(method, "login") == 0) {
    g_autoptr(FlValue) status = login_status();
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(status));
  } else if (strcmp(method, "setLogin") == 0) {
    if (args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_BOOL) {
      set_runs_at_login(self, fl_value_get_bool(args));
    }
    g_autoptr(FlValue) status = login_status();
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(status));
  } else if (strcmp(method, "loginSettings") == 0) {
    // Linux has no one place for it: nothing to open.
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (strcmp(method, "recent") == 0) {
    set_recent(self, args);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (strcmp(method, "mine") == 0) {
    set_mine(self, args);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (strcmp(method, "notify") == 0) {
    notify(self, string_at(args, "title"), string_at(args, "body"),
           string_at(args, "id"));
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond(call, response, &error)) {
    g_warning("zxscanner/desktop: %s", error->message);
  }
}

static void desktop_menu_dispose(GObject* object) {
  DesktopMenu* self = ZXS_DESKTOP_MENU(object);
  ungrab_keys(self);
  if (self->channel != nullptr) {
    fl_method_channel_set_method_call_handler(self->channel, nullptr, nullptr,
                                              nullptr);
  }
  g_clear_object(&self->channel);
#ifdef HAVE_INDICATOR
  g_clear_object(&self->indicator);
#endif
  if (self->bus != nullptr) {
    g_dbus_connection_signal_unsubscribe(self->bus, self->action_signal);
    g_dbus_connection_signal_unsubscribe(self->bus, self->closed_signal);
  }
  g_clear_object(&self->bus);
  g_clear_pointer(&self->notes, g_hash_table_unref);
  g_clear_pointer(&self->texts, g_hash_table_unref);
  g_clear_pointer(&self->recent_titles, g_ptr_array_unref);
  g_clear_pointer(&self->recent_texts, g_ptr_array_unref);
  g_clear_pointer(&self->mine_titles, g_ptr_array_unref);
  g_clear_pointer(&self->mine_ids, g_ptr_array_unref);
  g_clear_pointer(&self->icon_dir, g_free);
  g_clear_pointer(&self->icon_path, g_free);
  G_OBJECT_CLASS(desktop_menu_parent_class)->dispose(object);
}

static void desktop_menu_class_init(DesktopMenuClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = desktop_menu_dispose;
}

static void desktop_menu_init(DesktopMenu* self) {
  self->icon_on = TRUE;
  self->texts = g_hash_table_new_full(g_str_hash, g_str_equal, g_free, g_free);
  self->recent_titles = g_ptr_array_new_with_free_func(g_free);
  self->recent_texts = g_ptr_array_new_with_free_func(g_free);
  self->mine_titles = g_ptr_array_new_with_free_func(g_free);
  self->mine_ids = g_ptr_array_new_with_free_func(g_free);
  self->notes = g_hash_table_new_full(g_direct_hash, g_direct_equal, nullptr,
                                      g_free);
}

gboolean desktop_menu_at_login(gchar** arguments) {
  for (gchar** argument = arguments; argument != nullptr && *argument != nullptr;
       argument++) {
    if (g_strcmp0(*argument, "--autostart") == 0) {
      return TRUE;
    }
  }
  return FALSE;
}

DesktopMenu* desktop_menu_new(FlBinaryMessenger* messenger, GtkWindow* window,
                              gboolean at_login) {
  DesktopMenu* self =
      ZXS_DESKTOP_MENU(g_object_new(desktop_menu_get_type(), nullptr));
  self->window = window;
  self->start_hidden = at_login;
  // The menu goes with the window, and the handler with them.
  g_signal_connect(window, "delete-event", G_CALLBACK(delete_cb), self);
  write_icon(self);

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->channel = fl_method_channel_new(messenger, "zxscanner/desktop",
                                        FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(self->channel, method_call_cb,
                                            self, nullptr);

  self->bus = g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
  if (self->bus != nullptr) {
    self->action_signal = g_dbus_connection_signal_subscribe(
        self->bus, nullptr, "org.freedesktop.Notifications", "ActionInvoked",
        "/org/freedesktop/Notifications", nullptr, G_DBUS_SIGNAL_FLAGS_NONE,
        action_cb, self, nullptr);
    self->closed_signal = g_dbus_connection_signal_subscribe(
        self->bus, nullptr, "org.freedesktop.Notifications",
        "NotificationClosed", "/org/freedesktop/Notifications", nullptr,
        G_DBUS_SIGNAL_FLAGS_NONE, closed_cb, self, nullptr);
  }
  return self;
}
