#include "single_instance.h"

#include <shellapi.h>

#include <cwctype>
#include <functional>

#include "utils.h"

namespace {

// Marks the WM_COPYDATA of a later launch: "ZXSC".
constexpr ULONG_PTR kForwardedArguments = 0x5A585343;

// The class of the app's window (win32_window.cpp).
constexpr wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";

// How long a later launch waits for the first one's window, which appears
// a moment after the first launch: 30 times 100 ms.
constexpr int kWindowTries = 30;
constexpr DWORD kWindowTryDelay = 100;

// The name of this copy of the program in the session: a hash of its path
// in lower case. Another copy, such as a debug build beside the installed
// app, runs on its own.
std::wstring InstanceKey() {
  std::wstring path(MAX_PATH, L'\0');
  for (;;) {
    const DWORD length = ::GetModuleFileNameW(
        nullptr, path.data(), static_cast<DWORD>(path.size()));
    if (length == 0) {
      path.clear();
      break;
    }
    if (length < path.size()) {
      path.resize(length);
      break;
    }
    path.resize(path.size() * 2);
  }
  for (wchar_t& c : path) {
    c = static_cast<wchar_t>(std::towlower(c));
  }
  return L"ZXScanner-" + std::to_wstring(std::hash<std::wstring>{}(path));
}

struct WindowSearch {
  const wchar_t* key;
  HWND found;
};

BOOL CALLBACK FindInstanceWindow(HWND window, LPARAM lparam) {
  WindowSearch* search = reinterpret_cast<WindowSearch*>(lparam);
  wchar_t name[64];
  if (::GetClassNameW(window, name, static_cast<int>(ARRAYSIZE(name))) > 0 &&
      wcscmp(name, kWindowClassName) == 0 &&
      ::GetPropW(window, search->key) != nullptr) {
    search->found = window;
    return FALSE;
  }
  return TRUE;
}

// This launch's arguments, without the program, as UTF-8 strings each
// ended by a zero. Relative paths are made absolute: the running app may
// be in another folder. Links (a scheme before ':') stay as they are.
std::string ForwardedPayload() {
  std::string payload;
  int argc = 0;
  wchar_t** argv = ::CommandLineToArgvW(::GetCommandLineW(), &argc);
  if (argv == nullptr) {
    return payload;
  }
  for (int i = 1; i < argc; i++) {
    std::wstring argument = argv[i];
    const size_t colon = argument.find(L':');
    const bool link = colon != std::wstring::npos && colon > 1;
    if (!argument.empty() && argument[0] != L'-' && !link) {
      const DWORD size =
          ::GetFullPathNameW(argument.c_str(), 0, nullptr, nullptr);
      if (size > 0) {
        std::wstring full(size, L'\0');
        const DWORD written =
            ::GetFullPathNameW(argument.c_str(), size, full.data(), nullptr);
        if (written > 0 && written < size) {
          full.resize(written);
          argument = full;
        }
      }
    }
    payload += Utf8FromUtf16(argument.c_str());
    payload.push_back('\0');
  }
  ::LocalFree(argv);
  return payload;
}

}  // namespace

bool ClaimSingleInstance() {
  const std::wstring key = InstanceKey();
  // Kept for the life of the process: the system closes it at exit.
  HANDLE mutex = ::CreateMutexW(nullptr, FALSE, (L"Local\\" + key).c_str());
  if (mutex == nullptr || ::GetLastError() != ERROR_ALREADY_EXISTS) {
    return true;
  }
  WindowSearch search{key.c_str(), nullptr};
  for (int i = 0; i < kWindowTries && search.found == nullptr; i++) {
    if (i > 0) {
      ::Sleep(kWindowTryDelay);
    }
    ::EnumWindows(FindInstanceWindow, reinterpret_cast<LPARAM>(&search));
  }
  if (search.found == nullptr) {
    return true;
  }
  // This launch is in the foreground, and lets the running app take it.
  DWORD process = 0;
  ::GetWindowThreadProcessId(search.found, &process);
  ::AllowSetForegroundWindow(process);

  std::string payload = ForwardedPayload();
  COPYDATASTRUCT data{};
  data.dwData = kForwardedArguments;
  data.cbData = static_cast<DWORD>(payload.size());
  data.lpData = payload.empty() ? nullptr : payload.data();
  DWORD_PTR result = 0;
  ::SendMessageTimeoutW(search.found, WM_COPYDATA, 0,
                        reinterpret_cast<LPARAM>(&data), SMTO_ABORTIFHUNG,
                        5000, &result);
  return false;
}

void MarkInstanceWindow(HWND window) {
  ::SetPropW(window, InstanceKey().c_str(), window);
}

void UnmarkInstanceWindow(HWND window) {
  ::RemovePropW(window, InstanceKey().c_str());
}

std::optional<std::vector<std::string>> ForwardedArguments(UINT message,
                                                           LPARAM lparam) {
  if (message != WM_COPYDATA) {
    return std::nullopt;
  }
  const COPYDATASTRUCT* data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
  if (data == nullptr || data->dwData != kForwardedArguments) {
    return std::nullopt;
  }
  std::vector<std::string> arguments;
  const char* bytes = static_cast<const char*>(data->lpData);
  if (bytes == nullptr) {
    return arguments;
  }
  size_t start = 0;
  for (size_t i = 0; i < data->cbData; i++) {
    if (bytes[i] == '\0') {
      arguments.emplace_back(bytes + start, i - start);
      start = i + 1;
    }
  }
  return arguments;
}
