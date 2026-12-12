#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"
#include "single_instance.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  system_channel_ = std::make_unique<SystemChannel>(
      flutter_controller_->engine()->messenger(), GetHandle());
  desktop_menu_ = std::make_unique<DesktopMenu>(
      flutter_controller_->engine()->messenger(), GetHandle());
  entry_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "zxscanner/entry",
          &flutter::StandardMethodCodec::GetInstance());
  MarkInstanceWindow(GetHandle());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    // At login the app starts quietly in the tray: DesktopMenu shows the
    // window only when the tray icon is off.
    if (!desktop_menu_ || !desktop_menu_->LaunchedAtLogin()) {
      this->Show();
    }
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  // Closed by the user, the handle is gone here: WM_DESTROY below unmarks.
  if (HWND window = GetHandle()) {
    UnmarkInstanceWindow(window);
  }
  entry_channel_ = nullptr;
  desktop_menu_ = nullptr;
  system_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (system_channel_ &&
      system_channel_->HandleMessage(message, wparam, lparam)) {
    return 0;
  }
  if (desktop_menu_ && desktop_menu_->HandleMessage(message, wparam, lparam)) {
    return 0;
  }
  if (std::optional<std::vector<std::string>> arguments =
          ForwardedArguments(message, lparam)) {
    OpenForwarded(*arguments);
    return TRUE;
  }
  if (message == WM_DESTROY) {
    UnmarkInstanceWindow(hwnd);
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}

void FlutterWindow::OpenForwarded(const std::vector<std::string>& arguments) {
  HWND window = GetHandle();
  ::ShowWindow(window, ::IsIconic(window) ? SW_RESTORE : SW_SHOW);
  ::SetForegroundWindow(window);
  if (!entry_channel_) {
    return;
  }
  flutter::EncodableList list;
  for (const std::string& argument : arguments) {
    list.emplace_back(argument);
  }
  entry_channel_->InvokeMethod(
      "arguments", std::make_unique<flutter::EncodableValue>(std::move(list)));
}
