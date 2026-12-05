import 'package:injectable/injectable.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';

/// Whether this run was started by the login item (window hidden).
@injectable
class WasLaunchedAtLogin {
  const WasLaunchedAtLogin(this._loginItem);

  final LoginItemRepository _loginItem;

  Future<bool> call() => _loginItem.wasLaunchedAtLogin();
}
