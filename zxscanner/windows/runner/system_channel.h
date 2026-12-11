#ifndef RUNNER_SYSTEM_CHANNEL_H_
#define RUNNER_SYSTEM_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <map>
#include <memory>

// The Windows part of the channel `zxscanner/system`
// (lib/platform/system_actions.dart): joining a Wi-Fi network from its code
// with the WLAN API. Contacts, events and PDFs go to their apps as files
// from the Dart side.
class SystemChannel {
 public:
  // Posted to the window when a join ends, on the window's thread.
  static constexpr UINT kJoinDoneMessage = WM_APP + 0x5A;

  SystemChannel(flutter::BinaryMessenger* messenger, HWND window);
  ~SystemChannel();

  SystemChannel(const SystemChannel&) = delete;
  SystemChannel& operator=(const SystemChannel&) = delete;

  // Answers the join |message| tells of; false for any other message.
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  using Result = flutter::MethodResult<flutter::EncodableValue>;

  void Handle(const flutter::MethodCall<flutter::EncodableValue>& call,
              std::unique_ptr<Result> result);

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  HWND window_;
  // The joins still running, by the number their message carries.
  std::map<WPARAM, std::unique_ptr<Result>> pending_;
  WPARAM next_id_ = 1;
};

#endif  // RUNNER_SYSTEM_CHANNEL_H_
