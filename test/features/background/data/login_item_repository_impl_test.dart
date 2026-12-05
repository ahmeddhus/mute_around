import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/data/datasources/login_item_data_source.dart';
import 'package:mute_around/features/background/data/repositories/login_item_repository_impl.dart';
import 'package:mute_around/features/background/domain/entities/login_item_status.dart';

class MockLoginItemDataSource extends Mock implements LoginItemDataSource {}

void main() {
  late MockLoginItemDataSource source;
  late LoginItemRepositoryImpl repository;

  setUp(() {
    source = MockLoginItemDataSource();
    repository = LoginItemRepositoryImpl(source);
  });

  test('maps every status the runners send', () async {
    for (final status in LoginItemStatus.values) {
      when(() => source.status()).thenAnswer((_) async => status.name);
      expect(await repository.status(), Ok(status));
    }
  });

  test('setEnabled returns the status afterwards', () async {
    when(
      () => source.setEnabled(enabled: true),
    ).thenAnswer((_) async => 'blockedBySystem');
    expect(
      await repository.setEnabled(enabled: true),
      const Ok(LoginItemStatus.blockedBySystem),
    );
  });

  test('runner errors become failures', () async {
    when(() => source.setEnabled(enabled: true)).thenThrow(
      PlatformException(code: 'LOGIN_ITEM_FAILED', message: 'nope'),
    );
    expect(
      await repository.setEnabled(enabled: true),
      const Err<LoginItemStatus>(
        UnknownFailure('Could not add the login item: LOGIN_ITEM_FAILED nope'),
      ),
    );
    when(() => source.status()).thenAnswer((_) async => 'sideways');
    expect(
      (await repository.status()).failureOrNull,
      isA<UnknownFailure>(),
    );
    when(() => source.openSystemSettings()).thenThrow(MissingPluginException());
    expect(
      (await repository.openSystemSettings()).failureOrNull,
      isA<UnknownFailure>(),
    );
  });

  test('launched-at-login: unknown counts as a normal launch', () async {
    when(() => source.launchedAtLogin()).thenAnswer((_) async => true);
    expect(await repository.wasLaunchedAtLogin(), isTrue);
    when(() => source.launchedAtLogin()).thenThrow(MissingPluginException());
    expect(await repository.wasLaunchedAtLogin(), isFalse);
  });
}
