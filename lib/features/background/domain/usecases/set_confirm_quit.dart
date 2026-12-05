import 'package:injectable/injectable.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/repositories/background_preferences_repository.dart';

/// Turns the question before quitting on or off.
@injectable
class SetConfirmQuit {
  const SetConfirmQuit(this._preferences);

  final BackgroundPreferencesRepository _preferences;

  Future<Result<Unit>> call({required bool enabled}) =>
      _preferences.setConfirmQuit(enabled: enabled);
}
