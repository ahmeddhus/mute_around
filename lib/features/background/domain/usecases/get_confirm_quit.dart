import 'package:injectable/injectable.dart';
import 'package:mute_around/features/background/domain/repositories/background_preferences_repository.dart';

/// Whether quitting while processing asks first. Unreadable storage counts
/// as the default, asking.
@injectable
class GetConfirmQuit {
  const GetConfirmQuit(this._preferences);

  final BackgroundPreferencesRepository _preferences;

  Future<bool> call() async =>
      (await _preferences.confirmQuit()).valueOrNull ?? true;
}
