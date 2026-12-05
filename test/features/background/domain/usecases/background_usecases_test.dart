import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';
import 'package:mute_around/features/background/domain/repositories/background_preferences_repository.dart';
import 'package:mute_around/features/background/domain/repositories/login_item_repository.dart';
import 'package:mute_around/features/background/domain/usecases/apply_launch_at_login_default.dart';
import 'package:mute_around/features/background/domain/usecases/get_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/get_launch_at_login.dart';
import 'package:mute_around/features/background/domain/usecases/open_login_item_settings.dart';
import 'package:mute_around/features/background/domain/usecases/set_confirm_quit.dart';
import 'package:mute_around/features/background/domain/usecases/set_launch_at_login.dart';
import 'package:mute_around/features/background/domain/usecases/was_launched_at_login.dart';

class MockLoginItemRepository extends Mock implements LoginItemRepository {}

class MockPreferences extends Mock implements BackgroundPreferencesRepository {}

void main() {
  late MockLoginItemRepository loginItem;
  late MockPreferences preferences;

  setUp(() {
    loginItem = MockLoginItemRepository();
    preferences = MockPreferences();
  });

  group('ApplyLaunchAtLoginDefault', () {
    late ApplyLaunchAtLoginDefault apply;

    setUp(() {
      apply = ApplyLaunchAtLoginDefault(loginItem, preferences);
      when(
        () => loginItem.setEnabled(enabled: any(named: 'enabled')),
      ).thenAnswer((_) async => const Ok(LoginItemStatus.enabled));
      when(
        () => preferences.markLaunchAtLoginDefaultApplied(),
      ).thenAnswer((_) async => const Ok(unit));
    });

    test('first run: enables the login item and remembers it', () async {
      when(
        () => preferences.launchAtLoginDefaultApplied(),
      ).thenAnswer((_) async => const Ok(false));
      expect(await apply(), const Ok(unit));
      verifyInOrder([
        () => loginItem.setEnabled(enabled: true),
        () => preferences.markLaunchAtLoginDefaultApplied(),
      ]);
    });

    test('later runs leave the user\'s choice alone', () async {
      when(
        () => preferences.launchAtLoginDefaultApplied(),
      ).thenAnswer((_) async => const Ok(true));
      expect(await apply(), const Ok(unit));
      verifyNever(() => loginItem.setEnabled(enabled: any(named: 'enabled')));
      verifyNever(() => preferences.markLaunchAtLoginDefaultApplied());
    });

    test('enabling fails: not remembered, so the next run retries', () async {
      when(
        () => preferences.launchAtLoginDefaultApplied(),
      ).thenAnswer((_) async => const Ok(false));
      when(
        () => loginItem.setEnabled(enabled: true),
      ).thenAnswer((_) async => const Err(UnknownFailure('denied')));
      expect(await apply(), const Err<Unit>(UnknownFailure('denied')));
      verifyNever(() => preferences.markLaunchAtLoginDefaultApplied());
    });

    test('unreadable preferences: changes nothing', () async {
      when(
        () => preferences.launchAtLoginDefaultApplied(),
      ).thenAnswer((_) async => const Err(UnknownFailure('io')));
      expect(await apply(), const Err<Unit>(UnknownFailure('io')));
      verifyNever(() => loginItem.setEnabled(enabled: any(named: 'enabled')));
    });
  });

  test('GetConfirmQuit: stored value, or asking when unreadable', () async {
    final get = GetConfirmQuit(preferences);
    when(
      () => preferences.confirmQuit(),
    ).thenAnswer((_) async => const Ok(false));
    expect(await get(), isFalse);
    when(
      () => preferences.confirmQuit(),
    ).thenAnswer((_) async => const Err(UnknownFailure('io')));
    expect(await get(), isTrue);
  });

  test('pass-through use cases call the repositories', () async {
    when(
      () => loginItem.status(),
    ).thenAnswer((_) async => const Ok(LoginItemStatus.disabled));
    when(
      () => loginItem.setEnabled(enabled: false),
    ).thenAnswer((_) async => const Ok(LoginItemStatus.disabled));
    when(() => loginItem.wasLaunchedAtLogin()).thenAnswer((_) async => true);
    when(
      () => loginItem.openSystemSettings(),
    ).thenAnswer((_) async => const Ok(unit));
    when(
      () => preferences.setConfirmQuit(enabled: false),
    ).thenAnswer((_) async => const Ok(unit));

    expect(
      await GetLaunchAtLogin(loginItem)(),
      const Ok(LoginItemStatus.disabled),
    );
    expect(
      await SetLaunchAtLogin(loginItem)(enabled: false),
      const Ok(LoginItemStatus.disabled),
    );
    expect(await WasLaunchedAtLogin(loginItem)(), isTrue);
    expect(await OpenLoginItemSettings(loginItem)(), const Ok(unit));
    expect(
      await SetConfirmQuit(preferences)(enabled: false),
      const Ok(unit),
    );
  });
}
