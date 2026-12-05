import 'package:mute_around/app/tray/desktop_window.dart';
import 'package:mute_around/app/tray/tray_host.dart';
import 'package:mute_around/features/background/domain/usecases/get_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/set_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/was_launched_at_login.dart';
import 'package:mute_around/features/pipeline/domain/usecases/set_ui_visible.dart';

/// The desktop integration the app runs inside: the tray icon, the
/// main window, how to tell the engine whether the UI is visible, and what
/// running in the background needs (launch at login, asking before quit).
/// `main.dart` provides the real one; widget tests run without it.
final class DesktopShell {
  const DesktopShell({
    required this.tray,
    required this.window,
    required this.setUiVisible,
    required this.wasLaunchedAtLogin,
    required this.getConfirmQuit,
    required this.setConfirmQuit,
  });

  final TrayHost tray;
  final DesktopWindow window;
  final SetUiVisible setUiVisible;
  final WasLaunchedAtLogin wasLaunchedAtLogin;
  final GetConfirmQuit getConfirmQuit;
  final SetConfirmQuit setConfirmQuit;
}
