import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';
import 'package:mute_around/features/background/domain/usecases/get_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/get_launch_at_login.dart';
import 'package:mute_around/features/background/domain/usecases/open_login_item_settings.dart';
import 'package:mute_around/features/background/domain/usecases/set_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/set_launch_at_login.dart';

part 'background_settings_cubit.freezed.dart';
part 'background_settings_state.dart';

/// The Settings screen: start at login and ask before quitting.
@injectable
class BackgroundSettingsCubit extends Cubit<BackgroundSettingsState> {
  BackgroundSettingsCubit(
    this._getLaunchAtLogin,
    this._setLaunchAtLogin,
    this._openLoginItemSettings,
    this._getConfirmQuit,
    this._setConfirmQuit,
  ) : super(const BackgroundSettingsState());

  final GetLaunchAtLogin _getLaunchAtLogin;
  final SetLaunchAtLogin _setLaunchAtLogin;
  final OpenLoginItemSettings _openLoginItemSettings;
  final GetConfirmQuit _getConfirmQuit;
  final SetConfirmQuit _setConfirmQuit;

  /// Reads both settings. Also called when the window comes back, since the
  /// user may have changed the login item in the OS meanwhile.
  Future<void> load() async {
    final loginItem = await _getLaunchAtLogin();
    final confirmQuit = await _getConfirmQuit();
    if (isClosed) return;
    emit(
      state.copyWith(
        loginItem: loginItem.valueOrNull ?? state.loginItem,
        confirmQuit: confirmQuit,
        failure: loginItem.failureOrNull,
      ),
    );
  }

  Future<void> setLaunchAtLogin({required bool enabled}) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, failure: null));
    final result = await _setLaunchAtLogin(enabled: enabled);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => state.copyWith(busy: false, loginItem: value),
      Err(:final failure) => state.copyWith(busy: false, failure: failure),
    });
  }

  Future<void> setConfirmQuit({required bool enabled}) async {
    final before = state.confirmQuit;
    emit(state.copyWith(confirmQuit: enabled, failure: null));
    final result = await _setConfirmQuit(enabled: enabled);
    if (isClosed) return;
    if (result case Err(:final failure)) {
      emit(state.copyWith(confirmQuit: before, failure: failure));
    }
  }

  Future<void> openSystemSettings() async {
    final result = await _openLoginItemSettings();
    if (isClosed) return;
    if (result case Err(:final failure)) {
      emit(state.copyWith(failure: failure));
    }
  }
}

/// Creates the route-scoped [BackgroundSettingsCubit]; provided by the
/// app so the Settings route doesn't reach for the service locator (and
/// tests can fake it).
final class BackgroundSettingsCubitFactory {
  const BackgroundSettingsCubitFactory(this.create);

  final BackgroundSettingsCubit Function() create;
}
