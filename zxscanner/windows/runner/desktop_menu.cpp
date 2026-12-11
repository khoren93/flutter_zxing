#include "desktop_menu.h"

#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <strsafe.h>
#include <windowsx.h>

#include <cstring>

#include "resource.h"

namespace {

constexpr UINT kIconId = 1;

// The ids of the system-wide keys.
constexpr int kScanAreaKey = 0x5A01;
constexpr int kClipboardKey = 0x5A02;

// The menu's items; the recent codes follow kRecent, My codes kMine.
enum MenuItem : UINT {
  kScanArea = 1,
  kClipboard,
  kWebcam,
  kOpen,
  kSettings,
  kQuit,
  kRecent = 100,
  kMine = 1000,
};

// Longer titles of recent codes are cut, so the menu stays narrow.
constexpr size_t kTitleLength = 48;

std::wstring Widen(const std::string& utf8) {
  if (utf8.empty()) {
    return std::wstring();
  }
  const int size = MultiByteToWideChar(CP_UTF8, 0, utf8.data(),
                                       static_cast<int>(utf8.size()), nullptr, 0);
  std::wstring wide(static_cast<size_t>(size), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                      wide.data(), size);
  return wide;
}

std::string StringAt(const flutter::EncodableMap& map, const char* key) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) {
    return std::string();
  }
  if (const auto* text = std::get_if<std::string>(&it->second)) {
    return *text;
  }
  return std::string();
}

// A menu shows "&" as an underline under the next letter; "&&" is an "&".
std::wstring MenuLabel(std::wstring text) {
  if (text.size() > kTitleLength) {
    text = text.substr(0, kTitleLength - 1) + L"\x2026";
  }
  std::wstring out;
  for (const wchar_t c : text) {
    if (c == L'\r' || c == L'\n' || c == L'\t') {
      out += L' ';
      continue;
    }
    out += c;
    if (c == L'&') {
      out += L'&';
    }
  }
  return out;
}

HICON LoadAppIcon(int width_metric, int height_metric) {
  return static_cast<HICON>(LoadImageW(
      GetModuleHandle(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      GetSystemMetrics(width_metric), GetSystemMetrics(height_metric),
      LR_DEFAULTCOLOR));
}

}  // namespace

DesktopMenu::DesktopMenu(flutter::BinaryMessenger* messenger, HWND window)
    : window_(window),
      taskbar_created_(RegisterWindowMessageW(L"TaskbarCreated")) {
  icon_ = LoadAppIcon(SM_CXSMICON, SM_CYSMICON);
  large_icon_ = LoadAppIcon(SM_CXICON, SM_CYICON);
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "zxscanner/desktop",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<Result> result) {
        Handle(call, std::move(result));
      });
}

DesktopMenu::~DesktopMenu() {
  channel_->SetMethodCallHandler(nullptr);
  if (shown_) {
    NOTIFYICONDATAW data = {sizeof(data)};
    data.hWnd = window_;
    data.uID = kIconId;
    Shell_NotifyIconW(NIM_DELETE, &data);
  }
  if (scan_area_key_) {
    UnregisterHotKey(window_, kScanAreaKey);
  }
  if (clipboard_key_) {
    UnregisterHotKey(window_, kClipboardKey);
  }
  if (icon_) {
    DestroyIcon(icon_);
  }
  if (large_icon_) {
    DestroyIcon(large_icon_);
  }
}

void DesktopMenu::Handle(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<Result> result) {
  const flutter::EncodableValue* args = call.arguments();
  const std::string& method = call.method_name();
  if (method == "show") {
    texts_.clear();
    if (const auto* map = std::get_if<flutter::EncodableMap>(args)) {
      for (const auto& [key, value] : *map) {
        const auto* name = std::get_if<std::string>(&key);
        const auto* text = std::get_if<std::string>(&value);
        if (name && text) {
          texts_[*name] = *text;
        }
      }
    }
    if (!shown_) {
      shown_ = AddIcon();
      RegisterKeys();
    }
    result->Success(flutter::EncodableValue(flutter::EncodableMap{
        {flutter::EncodableValue("tray"), flutter::EncodableValue(shown_)},
        {flutter::EncodableValue("keys"),
         flutter::EncodableValue(scan_area_key_ && clipboard_key_)},
    }));
  } else if (method == "recent") {
    recent_.clear();
    if (const auto* list = std::get_if<flutter::EncodableList>(args)) {
      for (const auto& entry : *list) {
        if (const auto* code = std::get_if<flutter::EncodableMap>(&entry)) {
          recent_.emplace_back(Widen(StringAt(*code, "title")),
                               Widen(StringAt(*code, "text")));
        }
      }
    }
    result->Success();
  } else if (method == "mine") {
    mine_.clear();
    if (const auto* list = std::get_if<flutter::EncodableList>(args)) {
      for (const auto& entry : *list) {
        if (const auto* code = std::get_if<flutter::EncodableMap>(&entry)) {
          mine_.emplace_back(Widen(StringAt(*code, "title")),
                             StringAt(*code, "id"));
        }
      }
    }
    result->Success();
  } else if (method == "notify") {
    if (const auto* map = std::get_if<flutter::EncodableMap>(args)) {
      Notify(Widen(StringAt(*map, "title")), Widen(StringAt(*map, "body")),
             StringAt(*map, "id"));
    }
    result->Success();
  } else {
    result->NotImplemented();
  }
}

bool DesktopMenu::AddIcon() {
  NOTIFYICONDATAW data = {sizeof(data)};
  data.hWnd = window_;
  data.uID = kIconId;
  data.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP | NIF_SHOWTIP;
  data.uCallbackMessage = kTrayMessage;
  data.hIcon = icon_;
  StringCchCopyW(data.szTip, ARRAYSIZE(data.szTip), L"ZXScanner");
  if (!Shell_NotifyIconW(NIM_ADD, &data)) {
    return false;
  }
  // Clicks come with the point to open the menu at.
  data.uVersion = NOTIFYICON_VERSION_4;
  Shell_NotifyIconW(NIM_SETVERSION, &data);
  return true;
}

// Ctrl+Alt+S and Ctrl+Alt+V over any app; a key another app holds stays
// out of the menu.
void DesktopMenu::RegisterKeys() {
  const UINT modifiers = MOD_CONTROL | MOD_ALT | MOD_NOREPEAT;
  scan_area_key_ =
      RegisterHotKey(window_, kScanAreaKey, modifiers, 'S') != FALSE;
  clipboard_key_ =
      RegisterHotKey(window_, kClipboardKey, modifiers, 'V') != FALSE;
}

bool DesktopMenu::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == WM_HOTKEY) {
    const int key = static_cast<int>(wparam);
    if (key == kScanAreaKey) {
      Command("screenArea");
      return true;
    }
    if (key == kClipboardKey) {
      Command("clipboard");
      return true;
    }
    return false;
  }
  if (message == kTrayMessage) {
    switch (LOWORD(lparam)) {
      case NIN_SELECT:
      case NIN_KEYSELECT:
      case WM_CONTEXTMENU:
        ShowMenu(POINT{GET_X_LPARAM(wparam), GET_Y_LPARAM(wparam)});
        break;
      case NIN_BALLOONUSERCLICK:
        OpenWindow();
        if (!notified_id_.empty()) {
          channel_->InvokeMethod(
              "open", std::make_unique<flutter::EncodableValue>(notified_id_));
        }
        break;
    }
    return true;
  }
  if (taskbar_created_ != 0 && message == taskbar_created_ && shown_) {
    AddIcon();
  }
  return false;
}

void DesktopMenu::ShowMenu(POINT at) {
  HMENU menu = CreatePopupMenu();
  if (!menu) {
    return;
  }
  const auto add = [&](UINT id, const char* key, bool with_keys,
                       const char* keys) {
    std::wstring label = MenuLabel(Text(key));
    if (with_keys && texts_.count(keys) > 0) {
      // After a tab the keys stand at the right edge.
      label += L"\t" + Text(keys);
    }
    AppendMenuW(menu, MF_STRING, id, label.c_str());
  };
  add(kScanArea, "scanArea", scan_area_key_, "scanAreaKeys");
  add(kClipboard, "readClipboard", clipboard_key_, "clipboardKeys");
  add(kWebcam, "webcam", false, nullptr);
  if (!recent_.empty()) {
    AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(menu, MF_STRING | MF_GRAYED, 0,
                MenuLabel(Text("recent")).c_str());
    for (size_t i = 0; i < recent_.size(); i++) {
      AppendMenuW(menu, MF_STRING, kRecent + static_cast<UINT>(i),
                  MenuLabel(recent_[i].first).c_str());
    }
  }
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  if (!mine_.empty()) {
    // Destroyed with the menu.
    HMENU codes = CreatePopupMenu();
    if (codes) {
      for (size_t i = 0; i < mine_.size(); i++) {
        AppendMenuW(codes, MF_STRING, kMine + static_cast<UINT>(i),
                    MenuLabel(mine_[i].first).c_str());
      }
      AppendMenuW(menu, MF_POPUP, reinterpret_cast<UINT_PTR>(codes),
                  MenuLabel(Text("myCodes")).c_str());
    }
  }
  add(kOpen, "open", false, nullptr);
  add(kSettings, "settings", false, nullptr);
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  add(kQuit, "quit", false, nullptr);

  // The menu closes when the user clicks elsewhere only if the window is in
  // front; the empty message after it lets a second click work.
  SetForegroundWindow(window_);
  UINT flags = TPM_RIGHTBUTTON | TPM_RETURNCMD | TPM_NONOTIFY | TPM_BOTTOMALIGN;
  flags |= GetSystemMetrics(SM_MENUDROPALIGNMENT) ? TPM_RIGHTALIGN
                                                  : TPM_LEFTALIGN;
  const UINT chosen =
      static_cast<UINT>(TrackPopupMenuEx(menu, flags, at.x, at.y, window_,
                                         nullptr));
  PostMessage(window_, WM_NULL, 0, 0);
  DestroyMenu(menu);
  if (chosen != 0) {
    Run(chosen);
  }
}

void DesktopMenu::Run(UINT id) {
  switch (id) {
    case kScanArea:
      Command("screenArea");
      return;
    case kClipboard:
      Command("clipboard");
      return;
    case kWebcam:
      OpenWindow();
      Command("webcam");
      return;
    case kOpen:
      OpenWindow();
      return;
    case kSettings:
      OpenWindow();
      Command("settings");
      return;
    case kQuit:
      // Closed after this call: closing the window ends the app and this
      // menu with it.
      PostMessage(window_, WM_CLOSE, 0, 0);
      return;
  }
  if (id >= kMine && id - kMine < mine_.size()) {
    OpenWindow();
    channel_->InvokeMethod("openMine", std::make_unique<flutter::EncodableValue>(
                                           mine_[id - kMine].second));
    return;
  }
  if (id >= kRecent && id - kRecent < recent_.size()) {
    Copy(recent_[id - kRecent].second);
  }
}

void DesktopMenu::Command(const std::string& name) {
  channel_->InvokeMethod("command",
                         std::make_unique<flutter::EncodableValue>(name));
}

// A balloon from the tray icon; Windows 10 and 11 show it as a toast. A
// click opens the code.
void DesktopMenu::Notify(const std::wstring& title, const std::wstring& body,
                         const std::string& id) {
  if (!shown_) {
    return;
  }
  NOTIFYICONDATAW data = {sizeof(data)};
  data.hWnd = window_;
  data.uID = kIconId;
  data.uFlags = NIF_INFO;
  StringCchCopyW(data.szInfoTitle, ARRAYSIZE(data.szInfoTitle), title.c_str());
  // An empty text would take the balloon away.
  StringCchCopyW(data.szInfo, ARRAYSIZE(data.szInfo),
                 body.empty() ? L" " : body.c_str());
  data.dwInfoFlags = NIIF_USER | NIIF_LARGE_ICON;
  data.hBalloonIcon = large_icon_;
  if (Shell_NotifyIconW(NIM_MODIFY, &data)) {
    notified_id_ = id;
  }
}

void DesktopMenu::OpenWindow() {
  ShowWindow(window_, IsIconic(window_) ? SW_RESTORE : SW_SHOW);
  SetForegroundWindow(window_);
}

void DesktopMenu::Copy(const std::wstring& text) {
  if (!OpenClipboard(window_)) {
    return;
  }
  EmptyClipboard();
  const size_t bytes = (text.size() + 1) * sizeof(wchar_t);
  HGLOBAL memory = GlobalAlloc(GMEM_MOVEABLE, bytes);
  if (memory) {
    void* target = GlobalLock(memory);
    if (target) {
      std::memcpy(target, text.c_str(), bytes);
      GlobalUnlock(memory);
    }
    if (!target || !SetClipboardData(CF_UNICODETEXT, memory)) {
      GlobalFree(memory);
    }
  }
  CloseClipboard();
}

std::wstring DesktopMenu::Text(const std::string& key) const {
  const auto it = texts_.find(key);
  return Widen(it == texts_.end() ? key : it->second);
}
