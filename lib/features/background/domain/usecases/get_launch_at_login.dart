import 'package:injectable/injectable.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';

/// Whether Mute Around starts at login.
@injectable
class GetLaunchAtLogin {
  const GetLaunchAtLogin(this._loginItem);

  final LoginItemRepository _loginItem;

  Future<Result<LoginItemStatus>> call() => _loginItem.status();
}
