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
// ZxsOsTray); Icon in the tray and Open at login (board ZxsSettingsDesktop).
// The app's Dart side (lib/platform/desktop_menu.dart,
// lib/platform/login_item.dart) gives the texts, the recent codes and My
// codes, and does the scans, over the channel `zxscanner/desktop`.
//
// While the icon is on, closing the window hides it and the app keeps
// running in the tray, with its keys; Quit ends it. A launch at login
// (`--autostart`) starts with the window hidden, and shows it only when the
// icon is off.
class DesktopMenu {
 public:
  // Sent by the tray icon to the window.
  static constexpr UINT kTrayMessage = WM_APP + 0x5B;

  DesktopMenu(flutter::BinaryMessenger* messenger, HWND window);
  ~DesktopMenu();

  DesktopMenu(const DesktopMenu&) = delete;
  DesktopMenu& operator=(const DesktopMenu&) = delete;

  // Answers the tray icon's and the keys' messages, and WM_CLOSE while the
  // icon is on; false for any other.
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

  // Launched at login (`--autostart`): the window is not shown at the first
  // frame; `show` shows it when the icon is off.
  bool LaunchedAtLogin() const { return at_login_; }

 private:
  using Result = flutter::MethodResult<flutter::EncodableValue>;

  void Handle(const flutter::MethodCall<flutter::EncodableValue>& call,
              std::unique_ptr<Result> result);

  bool AddIcon();
  void RemoveIcon();
  // Adds or removes the icon as icon_on_ says.
  void PlaceIcon();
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
  // `show` came: the keys are registered.
  bool started_ = false;
  // The icon is in the tray.
  bool shown_ = false;
  // Icon in the tray, as the Dart side last sent it.
  bool icon_on_ = true;
  // The icon is there only for a notification, while the icon is off.
  bool for_notification_ = false;
  bool at_login_ = false;
  // At login, until `show`.
  bool start_hidden_ = false;
  // Quit was chosen: WM_CLOSE closes the window rather than hiding it.
  bool quitting_ = false;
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
