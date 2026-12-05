import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/data/datasources/login_item_data_source.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';

/// [LoginItemRepository] over the runner's channel; maps its errors to
/// [Failure]s.
@LazySingleton(as: LoginItemRepository)
class LoginItemRepositoryImpl implements LoginItemRepository {
  const LoginItemRepositoryImpl(this._source);

  final LoginItemDataSource _source;

  @override
  Future<Result<LoginItemStatus>> status() =>
      _guard('read the login item', () async => _parse(await _source.status()));

  @override
  Future<Result<LoginItemStatus>> setEnabled({required bool enabled}) => _guard(
    enabled ? 'add the login item' : 'remove the login item',
    () async => _parse(await _source.setEnabled(enabled: enabled)),
  );

  @override
  Future<bool> wasLaunchedAtLogin() async {
    try {
      return await _source.launchedAtLogin();
    } on Object {
      // Unknown: show the window, as a normal launch does.
      return false;
    }
  }

  @override
  Future<Result<Unit>> openSystemSettings() =>
      _guard('open the login items settings', () async {
        await _source.openSystemSettings();
        return unit;
      });

  static LoginItemStatus _parse(String status) =>
      LoginItemStatus.values.asNameMap()[status] ??
      (throw FormatException('Unknown login item status "$status"'));

  static Future<Result<T>> _guard<T>(
    String action,
    Future<T> Function() body,
  ) async {
    try {
      return Ok(await body());
    } on PlatformException catch (e) {
      return Err(UnknownFailure('Could not $action: ${e.code} ${e.message}'));
    } on Object catch (e) {
      return Err(UnknownFailure('Could not $action: $e'));
    }
  }
}
