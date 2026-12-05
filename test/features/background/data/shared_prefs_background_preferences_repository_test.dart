import 'package:flutter_test/flutter_test.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/data/repositories/shared_prefs_background_preferences_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FakeSharedPreferencesAsync prefs;
  late SharedPrefsBackgroundPreferencesRepository repository;

  setUp(() {
    prefs = FakeSharedPreferencesAsync();
    repository = SharedPrefsBackgroundPreferencesRepository(prefs);
  });

  test('defaults: default not applied yet, ask before quitting', () async {
    expect(await repository.launchAtLoginDefaultApplied(), const Ok(false));
    expect(await repository.confirmQuit(), const Ok(true));
  });

  test('round-trips both values', () async {
    expect(await repository.markLaunchAtLoginDefaultApplied(), const Ok(unit));
    expect(await repository.setConfirmQuit(enabled: false), const Ok(unit));
    expect(prefs.values, {
      'launch_at_login_default_applied': true,
      'confirm_quit': false,
    });
    final fresh = SharedPrefsBackgroundPreferencesRepository(prefs);
    expect(await fresh.launchAtLoginDefaultApplied(), const Ok(true));
    expect(await fresh.confirmQuit(), const Ok(false));
  });

  test('a value stored with the wrong type counts as missing', () async {
    await prefs.setString('confirm_quit', 'yes');
    expect(await repository.confirmQuit(), const Ok(true));
  });
}

/// In-memory [SharedPreferencesAsync] for tests (only what's used here).
class FakeSharedPreferencesAsync extends Fake
    implements SharedPreferencesAsync {
  final Map<String, Object> values = {};

  @override
  Future<bool?> getBool(String key) async =>
      // Mirror the real plugin: a value of the wrong type is a TypeError.
      values[key] as bool?;

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;

  @override
  Future<void> setString(String key, String value) async => values[key] = value;
}
