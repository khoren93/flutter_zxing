#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>
#include <string>
#include <vector>

#include "desktop_menu.h"
#include "system_channel.h"
#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // The system's actions for the app's codes: joining Wi-Fi.
  std::unique_ptr<SystemChannel> system_channel_;

  // The tray icon, the system-wide keys and the notifications.
  std::unique_ptr<DesktopMenu> desktop_menu_;

  // Hands the command lines of later launches to Dart (single_instance.h).
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      entry_channel_;

  // Brings the window to the front and gives |arguments| to Dart.
  void OpenForwarded(const std::vector<std::string>& arguments);
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
