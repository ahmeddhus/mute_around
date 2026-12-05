import 'dart:async';

import 'package:mute_around/app/tray/window_behavior.dart';
import 'package:mute_around/features/background/presentation/widgets/quit_confirmation_dialog.dart';

/// "Quit Mute Around" from the tray menu.
///
/// Once the app quits, meeting apps using the virtual mic hear silence, so
/// while audio is flowing it asks first (unless the user said not to). The
/// window is shown for the question and hidden again if the user keeps the
/// app running. The exit itself is the app's single exit path.
///
/// Only the tray item asks: an OS-initiated quit (log out, shut down) must
/// never wait on a dialog.
class QuitFlow {
  QuitFlow({
    required this._window,
    required this._isProcessing,
    required this._shouldConfirm,
    required this._confirm,
    required this._stopConfirming,
    required this._exit,
  });

  final WindowBehavior _window;
  final bool Function() _isProcessing;
  final Future<bool> Function() _shouldConfirm;

  /// Shows the question; `null` if there was nowhere to show it.
  final Future<QuitAnswer?> Function() _confirm;
  final Future<void> Function() _stopConfirming;
  final Future<void> Function() _exit;

  bool _asking = false;

  Future<void> quit() async {
    if (_asking) return;
    _asking = true;
    try {
      if (!_isProcessing() || !await _shouldConfirm()) return await _exit();
      final wasVisible = _window.isWindowVisible;
      _window.showWindow();
      final answer = await _confirm();
      if (answer == null || !answer.quit) {
        if (!wasVisible) _window.hideToTray();
        return;
      }
      if (answer.dontAskAgain) await _stopConfirming();
      await _exit();
    } finally {
      _asking = false;
    }
  }
}
