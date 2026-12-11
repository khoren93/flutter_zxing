#ifndef RUNNER_DESKTOP_MENU_H_
#define RUNNER_DESKTOP_MENU_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <map>
#include <memory>
#include <string>
#include <utility>
#include <vector>

// The tray icon with its menu, the system-wide keys Ctrl+Alt+S and
// Ctrl+Alt+V, and the notification after a scan from them (board
// ZxsOsTray). The app's Dart side (lib/platform/desktop_menu.dart) gives the
// texts, the recent codes and My codes, and does the scans, over the
// channel `zxscanner/desktop`.
class DesktopMenu {
 public:
  // Sent by the tray icon to the window.
  static constexpr UINT kTrayMessage = WM_APP + 0x5B;

  DesktopMenu(flutter::BinaryMessenger* messenger, HWND window);
  ~DesktopMenu();

  DesktopMenu(const DesktopMenu&) = delete;
  DesktopMenu& operator=(const DesktopMenu&) = delete;

  // Answers the tray icon's and the keys' messages; false for any other.
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  using Result = flutter::MethodResult<flutter::EncodableValue>;

  void Handle(const flutter::MethodCall<flutter::EncodableValue>& call,
              std::unique_ptr<Result> result);

  bool AddIcon();
  void RegisterKeys();
  void ShowMenu(POINT at);
  void Run(UINT id);
  void Command(const std::string& name);
  void Notify(const std::wstring& title, const std::wstring& body,
              const std::string& id);
  void OpenWindow();
  void Copy(const std::wstring& text);
  std::wstring Text(const std::string& key) const;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  HWND window_;
  // Sent to every window when Explorer starts again: the icon is added anew.
  UINT taskbar_created_;
  HICON icon_ = nullptr;
  HICON large_icon_ = nullptr;
  bool shown_ = false;
  bool scan_area_key_ = false;
  bool clipboard_key_ = false;
  std::map<std::string, std::string> texts_;
  // The recent codes, newest first: the title shown and the text copied.
  std::vector<std::pair<std::wstring, std::wstring>> recent_;
  // My codes, in their order: the title shown and the id opened.
  std::vector<std::pair<std::wstring, std::string>> mine_;
  // The code the last notification opens.
  std::string notified_id_;
};

#endif  // RUNNER_DESKTOP_MENU_H_
