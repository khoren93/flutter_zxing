#include "portal.h"

#include <gio/gio.h>
#include <gio/gunixfdlist.h>
#include <unistd.h>

#include <atomic>
#include <cstdlib>
#include <cstring>
#include <string>
#include <utility>

namespace zx_camera {
namespace portal {

namespace {

constexpr char kName[] = "org.freedesktop.portal.Desktop";
constexpr char kPath[] = "/org/freedesktop/portal/desktop";
constexpr char kCamera[] = "org.freedesktop.portal.Camera";

GDBusConnection* Bus() {
  // Of the process, which GIO keeps.
  static GDBusConnection* bus =
      g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, nullptr);
  return bus;
}

bool HasCamera() {
  GDBusConnection* bus = Bus();
  if (bus == nullptr) return false;
  g_autoptr(GVariant) reply = g_dbus_connection_call_sync(
      bus, kName, kPath, "org.freedesktop.DBus.Properties", "Get",
      g_variant_new("(ss)", kCamera, "version"), G_VARIANT_TYPE("(v)"),
      G_DBUS_CALL_FLAGS_NONE, 2000, nullptr, nullptr);
  return reply != nullptr;
}

/// What a question waits for: the answer on its request object, and the
/// reply to the call, which may come after the answer.
struct Question {
  std::function<void(ZxCameraPermissionMessage)> done;
  guint subscription = 0;
  std::string path;
  bool answered = false;
  int holders = 2;
};

void Release(Question* question) {
  if (--question->holders == 0) delete question;
}

void Answer(Question* question, ZxCameraPermissionMessage permission) {
  if (question->answered) return;
  question->answered = true;
  if (question->subscription != 0) {
    g_dbus_connection_signal_unsubscribe(Bus(), question->subscription);
    question->subscription = 0;
  }
  auto done = std::move(question->done);
  Release(question);
  done(permission);
}

void OnResponse(GDBusConnection*, const gchar*, const gchar*, const gchar*,
                const gchar*, GVariant* parameters, gpointer data) {
  guint32 response = 2;
  g_autoptr(GVariant) results = nullptr;
  g_variant_get(parameters, "(u@a{sv})", &response, &results);
  Answer(static_cast<Question*>(data), PermissionOf(response));
}

guint Subscribe(Question* question) {
  return g_dbus_connection_signal_subscribe(
      Bus(), kName, "org.freedesktop.portal.Request", "Response",
      question->path.c_str(), nullptr, G_DBUS_SIGNAL_FLAGS_NO_MATCH_RULE,
      OnResponse, question, nullptr);
}

void OnAsked(GObject* source, GAsyncResult* result, gpointer data) {
  auto* question = static_cast<Question*>(data);
  g_autoptr(GError) error = nullptr;
  g_autoptr(GVariant) reply =
      g_dbus_connection_call_finish(G_DBUS_CONNECTION(source), result, &error);
  if (reply == nullptr) {
    Answer(question, ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED);
  } else if (!question->answered) {
    const gchar* path = nullptr;
    g_variant_get(reply, "(&o)", &path);
    // Portals older than the handle token answer on a path of their own.
    if (question->path != path) {
      g_dbus_connection_signal_unsubscribe(Bus(), question->subscription);
      question->path = path;
      question->subscription = Subscribe(question);
    }
  }
  Release(question);
}

}  // namespace

bool IsUsed() {
  static const bool used = [] {
    const char* asked = std::getenv("ZX_CAMERA_PORTAL");
    const bool sandboxed = access("/.flatpak-info", F_OK) == 0 ||
                           (asked != nullptr && std::strcmp(asked, "1") == 0);
    return sandboxed && HasCamera();
  }();
  return used;
}

int OpenPipeWire() {
  GDBusConnection* bus = Bus();
  if (bus == nullptr) return -1;
  g_autoptr(GUnixFDList) fds = nullptr;
  g_autoptr(GVariant) reply = g_dbus_connection_call_with_unix_fd_list_sync(
      bus, kName, kPath, kCamera, "OpenPipeWireRemote",
      g_variant_new("(a{sv})", nullptr), G_VARIANT_TYPE("(h)"),
      G_DBUS_CALL_FLAGS_NONE, 5000, nullptr, &fds, nullptr, nullptr);
  if (reply == nullptr || fds == nullptr) return -1;
  gint32 index = -1;
  g_variant_get(reply, "(h)", &index);
  return g_unix_fd_list_get(fds, index, nullptr);
}

void Request(std::function<void(ZxCameraPermissionMessage)> done) {
  GDBusConnection* bus = Bus();
  if (bus == nullptr) {
    done(ZX_CAMERA_PERMISSION_MESSAGE_BLOCKED);
    return;
  }
  static std::atomic<int> asked{0};
  const std::string token = "zx_camera" + std::to_string(++asked);
  // Where the portal answers: by the name of the app on the bus and a token.
  std::string sender = g_dbus_connection_get_unique_name(bus) + 1;
  for (char& c : sender) {
    if (c == '.') c = '_';
  }
  auto* question = new Question;
  question->done = std::move(done);
  question->path = std::string(kPath) + "/request/" + sender + "/" + token;
  question->subscription = Subscribe(question);
  GVariantBuilder options;
  g_variant_builder_init(&options, G_VARIANT_TYPE_VARDICT);
  g_variant_builder_add(&options, "{sv}", "handle_token",
                        g_variant_new_string(token.c_str()));
  // The user may take long to answer.
  g_dbus_connection_call(bus, kName, kPath, kCamera, "AccessCamera",
                         g_variant_new("(a{sv})", &options),
                         G_VARIANT_TYPE("(o)"), G_DBUS_CALL_FLAGS_NONE,
                         G_MAXINT, nullptr, OnAsked, question);
}

}  // namespace portal
}  // namespace zx_camera
