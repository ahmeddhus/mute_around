import 'package:injectable/injectable.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';

/// Opens the OS page where login items are allowed or blocked.
@injectable
class OpenLoginItemSettings {
  const OpenLoginItemSettings(this._loginItem);

  final LoginItemRepository _loginItem;

  Future<Result<Unit>> call() => _loginItem.openSystemSettings();
}
