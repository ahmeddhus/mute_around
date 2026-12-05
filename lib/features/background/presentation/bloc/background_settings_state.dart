part of 'background_settings_cubit.dart';

@freezed
abstract class BackgroundSettingsState with _$BackgroundSettingsState {
  const factory BackgroundSettingsState({
    /// `null` until first read (or if it can't be read).
    LoginItemStatus? loginItem,
    @Default(true) bool confirmQuit,

    /// Changing the login item is in progress.
    @Default(false) bool busy,

    /// The last action's failure.
    Failure? failure,
  }) = _BackgroundSettingsState;
}
