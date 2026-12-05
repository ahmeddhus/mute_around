import 'package:mute_around/core/result.dart';

/// The user's choices about keeping Mute Around running in the background.
abstract interface class BackgroundPreferencesRepository {
  /// Whether launch at login was already turned on once by default. It is
  /// applied only on the first run, so a user who turns it off keeps it off.
  Future<Result<bool>> launchAtLoginDefaultApplied();

  Future<Result<Unit>> markLaunchAtLoginDefaultApplied();

  /// Whether quitting while processing asks first (default `true`).
  Future<Result<bool>> confirmQuit();

  Future<Result<Unit>> setConfirmQuit({required bool enabled});
}
