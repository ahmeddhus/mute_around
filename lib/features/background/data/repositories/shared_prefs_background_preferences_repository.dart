import 'package:injectable/injectable.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/repositories/background_preferences_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [BackgroundPreferencesRepository] backed by `shared_preferences`.
@LazySingleton(as: BackgroundPreferencesRepository)
class SharedPrefsBackgroundPreferencesRepository
    implements BackgroundPreferencesRepository {
  const SharedPrefsBackgroundPreferencesRepository(this._prefs);

  static const launchAtLoginDefaultAppliedKey =
      'launch_at_login_default_applied';
  static const confirmQuitKey = 'confirm_quit';

  final SharedPreferencesAsync _prefs;

  @override
  Future<Result<bool>> launchAtLoginDefaultApplied() =>
      _read(launchAtLoginDefaultAppliedKey, fallback: false);

  @override
  Future<Result<Unit>> markLaunchAtLoginDefaultApplied() =>
      _write(launchAtLoginDefaultAppliedKey, value: true);

  @override
  Future<Result<bool>> confirmQuit() => _read(confirmQuitKey, fallback: true);

  @override
  Future<Result<Unit>> setConfirmQuit({required bool enabled}) =>
      _write(confirmQuitKey, value: enabled);

  Future<Result<bool>> _read(String key, {required bool fallback}) async {
    try {
      return Ok(await _prefs.getBool(key) ?? fallback);
    } on Object catch (e) {
      // A value stored with the wrong type throws; treat it as missing.
      if (e is TypeError) return Ok(fallback);
      return Err(UnknownFailure('Could not read $key: $e'));
    }
  }

  Future<Result<Unit>> _write(String key, {required bool value}) async {
    try {
      await _prefs.setBool(key, value);
      return const Ok(unit);
    } on Object catch (e) {
      return Err(UnknownFailure('Could not save $key: $e'));
    }
  }
}
