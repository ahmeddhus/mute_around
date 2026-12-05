import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';
import 'package:mute_around/features/background/domain/usecases/get_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/get_launch_at_login.dart';
import 'package:mute_around/features/background/domain/usecases/open_login_item_settings.dart';
import 'package:mute_around/features/background/domain/usecases/set_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/set_launch_at_login.dart';
import 'package:mute_around/features/background/presentation/bloc/background_settings_cubit.dart';

class MockGetLaunchAtLogin extends Mock implements GetLaunchAtLogin {}

class MockSetLaunchAtLogin extends Mock implements SetLaunchAtLogin {}

class MockOpenLoginItemSettings extends Mock implements OpenLoginItemSettings {}

class MockGetConfirmQuit extends Mock implements GetConfirmQuit {}

class MockSetConfirmQuit extends Mock implements SetConfirmQuit {}

void main() {
  late MockGetLaunchAtLogin getLaunchAtLogin;
  late MockSetLaunchAtLogin setLaunchAtLogin;
  late MockOpenLoginItemSettings openSettings;
  late MockGetConfirmQuit getConfirmQuit;
  late MockSetConfirmQuit setConfirmQuit;

  const failure = UnknownFailure('nope');

  BackgroundSettingsCubit build() => BackgroundSettingsCubit(
    getLaunchAtLogin,
    setLaunchAtLogin,
    openSettings,
    getConfirmQuit,
    setConfirmQuit,
  );

  setUp(() {
    getLaunchAtLogin = MockGetLaunchAtLogin();
    setLaunchAtLogin = MockSetLaunchAtLogin();
    openSettings = MockOpenLoginItemSettings();
    getConfirmQuit = MockGetConfirmQuit();
    setConfirmQuit = MockSetConfirmQuit();
    when(
      () => getLaunchAtLogin(),
    ).thenAnswer((_) async => const Ok(LoginItemStatus.enabled));
    when(() => getConfirmQuit()).thenAnswer((_) async => false);
    when(
      () => setConfirmQuit(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async => const Ok(unit));
    when(() => openSettings()).thenAnswer((_) async => const Ok(unit));
  });

  blocTest<BackgroundSettingsCubit, BackgroundSettingsState>(
    'load reads both settings',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const BackgroundSettingsState(
        loginItem: .enabled,
        confirmQuit: false,
      ),
    ],
  );

  blocTest<BackgroundSettingsCubit, BackgroundSettingsState>(
    'load: an unreadable login item shows the failure',
    setUp: () => when(
      () => getLaunchAtLogin(),
    ).thenAnswer((_) async => const Err(failure)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const BackgroundSettingsState(confirmQuit: false, failure: failure),
    ],
  );

  blocTest<BackgroundSettingsCubit, BackgroundSettingsState>(
    'turning launch at login on shows busy, then the OS status',
    setUp: () => when(
      () => setLaunchAtLogin(enabled: true),
    ).thenAnswer((_) async => const Ok(LoginItemStatus.blockedBySystem)),
    build: build,
    seed: () => const BackgroundSettingsState(loginItem: .disabled),
    act: (cubit) => cubit.setLaunchAtLogin(enabled: true),
    expect: () => [
      const BackgroundSettingsState(loginItem: .disabled, busy: true),
      const BackgroundSettingsState(loginItem: .blockedBySystem),
    ],
  );

  blocTest<BackgroundSettingsCubit, BackgroundSettingsState>(
    'turning launch at login off fails: status kept, failure shown',
    setUp: () => when(
      () => setLaunchAtLogin(enabled: false),
    ).thenAnswer((_) async => const Err(failure)),
    build: build,
    seed: () => const BackgroundSettingsState(loginItem: .enabled),
    act: (cubit) => cubit.setLaunchAtLogin(enabled: false),
    expect: () => [
      const BackgroundSettingsState(loginItem: .enabled, busy: true),
      const BackgroundSettingsState(loginItem: .enabled, failure: failure),
    ],
  );

  blocTest<BackgroundSettingsCubit, BackgroundSettingsState>(
    'ask before quitting: saved; reverted if saving fails',
    setUp: () => when(
      () => setConfirmQuit(enabled: true),
    ).thenAnswer((_) async => const Err(failure)),
    build: build,
    act: (cubit) async {
      await cubit.setConfirmQuit(enabled: false);
      await cubit.setConfirmQuit(enabled: true);
    },
    expect: () => [
      const BackgroundSettingsState(confirmQuit: false),
      const BackgroundSettingsState(),
      const BackgroundSettingsState(confirmQuit: false, failure: failure),
    ],
    verify: (_) => verify(() => setConfirmQuit(enabled: false)).called(1),
  );

  blocTest<BackgroundSettingsCubit, BackgroundSettingsState>(
    'opening System Settings: a failure is shown',
    setUp: () => when(
      () => openSettings(),
    ).thenAnswer((_) async => const Err(failure)),
    build: build,
    act: (cubit) => cubit.openSystemSettings(),
    expect: () => [const BackgroundSettingsState(failure: failure)],
  );
}
