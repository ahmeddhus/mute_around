import 'package:injectable/injectable.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';

/// Turns starting at login on or off; returns the status afterwards.
@injectable
class SetLaunchAtLogin {
  const SetLaunchAtLogin(this._loginItem);

  final LoginItemRepository _loginItem;

  Future<Result<LoginItemStatus>> call({required bool enabled}) =>
      _loginItem.setEnabled(enabled: enabled);
}
