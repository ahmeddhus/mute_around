/// Whether Mute Around starts when the user logs in.
enum LoginItemStatus {
  /// Registered and allowed: the app starts at login, hidden in the tray.
  enabled,

  /// Not registered.
  disabled,

  /// Registered, but the user turned it off in the OS (System Settings →
  /// Login Items on macOS, Task Manager → Startup apps on Windows) or the OS
  /// is waiting for their approval. Only they can turn it back on there.
  blockedBySystem,
}
