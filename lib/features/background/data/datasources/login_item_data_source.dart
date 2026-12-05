import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// The app runner's login-item API, on the `mute_around/startup` channel
/// (macOS: `macos/Runner/AppDelegate.swift`, SMAppService; Windows:
/// `windows/runner/startup_channel.cpp`, the per-user Run registry key).
///
/// Channel contract:
/// - `loginItemStatus` → `"enabled"`, `"disabled"` or `"blockedBySystem"`
/// - `setLoginItemEnabled(bool)` → the status afterwards
/// - `launchedAtLogin` → `bool`
/// - `openLoginItemSettings` → `null`
///
/// Throws [PlatformException] or [MissingPluginException]; the repository
/// maps them to failures.
abstract interface class LoginItemDataSource {
  Future<String> status();

  Future<String> setEnabled({required bool enabled});

  Future<bool> launchedAtLogin();

  Future<void> openSystemSettings();
}

@LazySingleton(as: LoginItemDataSource)
class ChannelLoginItemDataSource implements LoginItemDataSource {
  ChannelLoginItemDataSource();

  static const channel = MethodChannel('mute_around/startup');

  @override
  Future<String> status() async =>
      await channel.invokeMethod<String>('loginItemStatus') ?? '';

  @override
  Future<String> setEnabled({required bool enabled}) async =>
      await channel.invokeMethod<String>('setLoginItemEnabled', enabled) ?? '';

  @override
  Future<bool> launchedAtLogin() async =>
      await channel.invokeMethod<bool>('launchedAtLogin') ?? false;

  @override
  Future<void> openSystemSettings() =>
      channel.invokeMethod<void>('openLoginItemSettings');
}
