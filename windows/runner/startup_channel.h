#ifndef RUNNER_STARTUP_CHANNEL_H_
#define RUNNER_STARTUP_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>

#include <memory>

// The `mute_around/startup` method channel: the login item that starts Mute
// Around when the user logs in (a value under the per-user Run registry key)
// and whether this run was started by it. The contract is documented in
// lib/features/background/data/datasources/login_item_data_source.dart.
class StartupChannel {
 public:
  // The argument the login item starts the app with; the window then stays
  // hidden and the app runs from the notification area.
  static constexpr char kStartHiddenArgument[] = "--hidden";

  StartupChannel(flutter::BinaryMessenger* messenger, bool launched_at_login);

 private:
  void Handle(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  const bool launched_at_login_;
};

#endif  // RUNNER_STARTUP_CHANNEL_H_
