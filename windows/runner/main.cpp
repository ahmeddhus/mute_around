#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "startup_channel.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();
  const bool start_hidden =
      std::find(command_line_arguments.begin(), command_line_arguments.end(),
                StartupChannel::kStartHiddenArgument) !=
      command_line_arguments.end();

  // One instance at a time. With the login item Mute Around is usually
  // already running, hidden in the notification area, when the user opens
  // it again: show that instance's window instead of starting a second
  // engine. Debug builds use their own name so they run beside a release.
#ifdef _DEBUG
  constexpr wchar_t kInstanceMutex[] = L"Local\\MuteAround.Instance.Debug";
#else
  constexpr wchar_t kInstanceMutex[] = L"Local\\MuteAround.Instance";
#endif
  HANDLE instance_mutex = ::CreateMutexW(nullptr, FALSE, kInstanceMutex);
  if (instance_mutex != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
    if (!start_hidden) {
      if (HWND running = ::FindWindowW(L"FLUTTER_RUNNER_WIN32_WINDOW",
                                       L"Mute Around")) {
        ::ShowWindow(running, ::IsIconic(running) ? SW_RESTORE : SW_SHOW);
        ::SetForegroundWindow(running);
      }
    }
    ::CloseHandle(instance_mutex);
    ::CoUninitialize();
    return EXIT_SUCCESS;
  }

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project, start_hidden);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"Mute Around", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  if (instance_mutex != nullptr) ::CloseHandle(instance_mutex);
  return EXIT_SUCCESS;
}
