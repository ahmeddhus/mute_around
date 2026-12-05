#include "startup_channel.h"

#include <flutter/standard_method_codec.h>
#include <windows.h>

// After windows.h, which it needs.
#include <shellapi.h>

#include <cstring>
#include <string>
#include <variant>
#include <vector>

namespace {

constexpr wchar_t kRunKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
// Where Task Manager → Startup apps (and Settings → Apps → Startup) records
// the user turning an entry off.
constexpr wchar_t kStartupApprovedKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\"
    L"StartupApproved\\Run";
constexpr wchar_t kValueName[] = L"Mute Around";

// `"C:\...\mute_around.exe" --hidden`, or empty if the path is unavailable.
std::wstring LoginCommand() {
  std::vector<wchar_t> path(MAX_PATH);
  for (;;) {
    const DWORD length = ::GetModuleFileNameW(
        nullptr, path.data(), static_cast<DWORD>(path.size()));
    if (length == 0) return L"";
    if (length < path.size()) {
      const char* hidden = StartupChannel::kStartHiddenArgument;
      return L"\"" + std::wstring(path.data(), length) + L"\" " +
             std::wstring(hidden, hidden + std::strlen(hidden));
    }
    path.resize(path.size() * 2);
  }
}

bool RunValueExists() {
  return ::RegGetValueW(HKEY_CURRENT_USER, kRunKey, kValueName, RRF_RT_REG_SZ,
                        nullptr, nullptr, nullptr) == ERROR_SUCCESS;
}

// Windows stores a small binary value per entry; an odd first byte means the
// user turned it off.
bool TurnedOffInTaskManager() {
  BYTE data[64] = {};
  DWORD size = sizeof(data);
  if (::RegGetValueW(HKEY_CURRENT_USER, kStartupApprovedKey, kValueName,
                     RRF_RT_REG_BINARY, nullptr, data,
                     &size) != ERROR_SUCCESS ||
      size == 0) {
    return false;
  }
  return (data[0] & 1) != 0;
}

std::string Status() {
  if (!RunValueExists()) return "disabled";
  return TurnedOffInTaskManager() ? "blockedBySystem" : "enabled";
}

LSTATUS SetEnabled(bool enabled) {
  if (!enabled) {
    const LSTATUS status =
        ::RegDeleteKeyValueW(HKEY_CURRENT_USER, kRunKey, kValueName);
    return status == ERROR_FILE_NOT_FOUND ? ERROR_SUCCESS : status;
  }
  const std::wstring command = LoginCommand();
  if (command.empty()) return static_cast<LSTATUS>(::GetLastError());
  return ::RegSetKeyValueW(
      HKEY_CURRENT_USER, kRunKey, kValueName, REG_SZ, command.c_str(),
      static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t)));
}

}  // namespace

StartupChannel::StartupChannel(flutter::BinaryMessenger* messenger,
                               bool launched_at_login)
    : channel_(std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          messenger, "mute_around/startup",
          &flutter::StandardMethodCodec::GetInstance())),
      launched_at_login_(launched_at_login) {
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { Handle(call, std::move(result)); });
}

void StartupChannel::Handle(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const std::string& method = call.method_name();
  if (method == "launchedAtLogin") {
    result->Success(flutter::EncodableValue(launched_at_login_));
  } else if (method == "loginItemStatus") {
    result->Success(flutter::EncodableValue(Status()));
  } else if (method == "setLoginItemEnabled") {
    const auto* enabled = std::get_if<bool>(call.arguments());
    if (enabled == nullptr) {
      result->Error("BAD_ARGUMENTS", "Expected a bool");
      return;
    }
    const LSTATUS status = SetEnabled(*enabled);
    if (status != ERROR_SUCCESS) {
      result->Error("LOGIN_ITEM_FAILED",
                    "Registry error " + std::to_string(status));
      return;
    }
    result->Success(flutter::EncodableValue(Status()));
  } else if (method == "openLoginItemSettings") {
    const auto opened = reinterpret_cast<INT_PTR>(
        ::ShellExecuteW(nullptr, L"open", L"ms-settings:startupapps", nullptr,
                        nullptr, SW_SHOWNORMAL));
    if (opened <= 32) {
      result->Error("OPEN_FAILED", "Could not open Startup apps settings");
      return;
    }
    result->Success();
  } else {
    result->NotImplemented();
  }
}
