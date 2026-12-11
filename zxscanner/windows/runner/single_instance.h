#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

#include <optional>
#include <string>
#include <vector>

// The app runs once per user session and copy of the program. A later
// launch, such as a link or files opened with the app, hands its command
// line to the first one's window with WM_COPYDATA and exits; the window
// comes to the front and gives it to Dart over zxscanner/entry
// (LaterLaunches in lib/platform/entry_links.dart).

// Takes the app's place in the session. False when the app already runs:
// this launch's command line went to its window, and this launch should
// exit. True also when the running app has no window to take it, so that a
// launch is never lost.
bool ClaimSingleInstance();

// Marks |window| as the one later launches hand their command lines to;
// UnmarkInstanceWindow before it is destroyed.
void MarkInstanceWindow(HWND window);
void UnmarkInstanceWindow(HWND window);

// The command line a later launch handed over, without the program, if
// |message| is one; std::nullopt for any other message.
std::optional<std::vector<std::string>> ForwardedArguments(UINT message,
                                                           LPARAM lparam);

#endif  // RUNNER_SINGLE_INSTANCE_H_
