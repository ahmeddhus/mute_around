import 'package:injectable/injectable.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/repositories/background_preferences_repository.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';

/// Turns launch at login on, once, on the first run: the virtual mic only
/// carries audio while the app runs, so by default it starts with the
/// user's session. Later runs leave the user's choice alone. If enabling
/// fails, the next run tries again.
@injectable
class ApplyLaunchAtLoginDefault {
  const ApplyLaunchAtLoginDefault(this._loginItem, this._preferences);

  final LoginItemRepository _loginItem;
  final BackgroundPreferencesRepository _preferences;

  Future<Result<Unit>> call() async {
    switch (await _preferences.launchAtLoginDefaultApplied()) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: true):
        return const Ok(unit);
      case Ok(value: false):
        break;
    }
    if (await _loginItem.setEnabled(enabled: true) case Err(:final failure)) {
      return Err(failure);
    }
    return _preferences.markLaunchAtLoginDefaultApplied();
  }
}
