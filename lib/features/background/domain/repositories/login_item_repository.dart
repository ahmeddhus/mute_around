import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';

/// The OS login item that starts Mute Around, hidden, when the user logs in.
abstract interface class LoginItemRepository {
  Future<Result<LoginItemStatus>> status();

  /// Registers or removes the login item; returns the status afterwards
  /// (which can be [LoginItemStatus.blockedBySystem] after enabling).
  Future<Result<LoginItemStatus>> setEnabled({required bool enabled});

  /// Whether this run was started by the login item. Such runs start with
  /// the window hidden.
  Future<bool> wasLaunchedAtLogin();

  /// Opens the OS page where the user allows or blocks login items.
  Future<Result<Unit>> openSystemSettings();
}
