#include "my_application.h"

#include <flutter_linux/flutter_linux.h>

#include <cstring>

#include "desktop_menu.h"
#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  // The window, once there is one; cleared when it goes.
  GtkWindow* window;
  // Hands the command lines of later launches to Dart (LaterLaunches in
  // lib/platform/entry_links.dart).
  FlMethodChannel* entry_channel;
  // Started at login (`--autostart`): the window waits for the tray menu,
  // which shows it only when the tray icon is off.
  gboolean at_login;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  if (!self->at_login) {
    gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
  }
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  // The app has one window: a later activation brings it to the front.
  if (self->window != nullptr) {
    gtk_window_present(self->window);
    return;
  }

  self->at_login = desktop_menu_at_login(self->dart_entrypoint_arguments);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  self->window = window;
  g_object_add_weak_pointer(G_OBJECT(window),
                            reinterpret_cast<gpointer*>(&self->window));
  gtk_window_set_default_size(window, 1280, 720);

  // If you want to use a header bar, uncomment the following lines.
  // Header bars are commonly used in GNOME based desktop environments and
  // allow additional widgets to be added to the title bar.
  // See https://docs.gtk.org/gtk3/class.HeaderBar.html
  // GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
  // gtk_widget_show(GTK_WIDGET(header_bar));
  // gtk_header_bar_set_show_close_button(header_bar, TRUE);
  // gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));

  gtk_window_set_title(window, "ZXScanner");

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  // The tray icon, the system-wide keys and the notifications; they go
  // with the window.
  DesktopMenu* desktop_menu = desktop_menu_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), window,
      self->at_login);
  g_object_set_data_full(G_OBJECT(window), "zxscanner-desktop-menu",
                         desktop_menu, g_object_unref);

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_clear_object(&self->entry_channel);
  self->entry_channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "zxscanner/entry", FL_METHOD_CODEC(codec));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// The arguments of |command_line| without the program. A relative path is
// made absolute from the folder of the launch, which may not be the app's.
static gchar** command_line_arguments(GApplicationCommandLine* command_line) {
  gint argc = 0;
  g_auto(GStrv) argv =
      g_application_command_line_get_arguments(command_line, &argc);
  GPtrArray* arguments = g_ptr_array_new();
  for (gint i = 1; i < argc; i++) {
    const gchar* argument = argv[i];
    gchar* path = nullptr;
    // A relative path: not a flag, a link, a file: URI or an absolute path.
    if (argument[0] != '\0' && argument[0] != '-' &&
        !g_path_is_absolute(argument) && strchr(argument, ':') == nullptr) {
      g_autoptr(GFile) file =
          g_application_command_line_create_file_for_arg(command_line,
                                                         argument);
      path = g_file_get_path(file);
    }
    g_ptr_array_add(arguments, path != nullptr ? path : g_strdup(argument));
  }
  g_ptr_array_add(arguments, nullptr);
  return reinterpret_cast<gchar**>(g_ptr_array_free(arguments, FALSE));
}

// Implements GApplication::command_line.
//
// The app runs once. Its first launch is the primary instance and gets its
// own command line here; a later launch finds it on D-Bus, its command line
// comes here too, and it exits. The first one starts Dart with it; a later
// one brings the window to the front and goes to Dart over zxscanner/entry,
// which opens its link or its files.
static gint my_application_command_line(GApplication* application,
                                        GApplicationCommandLine* command_line) {
  MyApplication* self = MY_APPLICATION(application);
  gchar** arguments = command_line_arguments(command_line);

  if (self->window == nullptr) {
    g_strfreev(self->dart_entrypoint_arguments);
    self->dart_entrypoint_arguments = arguments;
    g_application_activate(application);
    return 0;
  }

  gtk_window_present(self->window);
  if (self->entry_channel != nullptr) {
    g_autoptr(FlValue) list = fl_value_new_list();
    for (gchar** argument = arguments; *argument != nullptr; argument++) {
      fl_value_append_take(list, fl_value_new_string(*argument));
    }
    fl_method_channel_invoke_method(self->entry_channel, "arguments", list,
                                    nullptr, nullptr, nullptr);
  }
  g_strfreev(arguments);
  return 0;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_object(&self->entry_channel);
  if (self->window != nullptr) {
    g_object_remove_weak_pointer(G_OBJECT(self->window),
                                 reinterpret_cast<gpointer*>(&self->window));
    self->window = nullptr;
  }
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->command_line = my_application_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  // Unique (no G_APPLICATION_NON_UNIQUE): a later launch hands its command
  // line to the first one over D-Bus and exits; see
  // my_application_command_line. GApplication's own local_command_line does
  // that, and leaves options it does not know to the app.
  return MY_APPLICATION(g_object_new(
      my_application_get_type(), "application-id", APPLICATION_ID, "flags",
      G_APPLICATION_HANDLES_COMMAND_LINE, nullptr));
}
