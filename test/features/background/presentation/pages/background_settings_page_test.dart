import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mute_around/core/failures.dart';
import 'package:mute_around/core/platform.dart';
import 'package:mute_around/features/background/presentation/bloc/background_settings_cubit.dart';
import 'package:mute_around/features/background/presentation/pages/background_settings_page.dart';

class MockBackgroundSettingsCubit extends MockCubit<BackgroundSettingsState>
    implements BackgroundSettingsCubit {}

void main() {
  late MockBackgroundSettingsCubit cubit;

  setUp(() {
    cubit = MockBackgroundSettingsCubit();
    when(() => cubit.load()).thenAnswer((_) async {});
    when(
      () => cubit.setLaunchAtLogin(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async {});
    when(
      () => cubit.setConfirmQuit(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async {});
    when(() => cubit.openSystemSettings()).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester,
    BackgroundSettingsState state, {
    HostPlatform platform = .macos,
  }) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      RepositoryProvider.value(
        value: HostInfo(platform),
        child: MaterialApp(
          home: BlocProvider<BackgroundSettingsCubit>.value(
            value: cubit,
            child: const BackgroundSettingsPage(),
          ),
        ),
      ),
    );
  }

  bool switchValue(WidgetTester tester, String title) => tester
      .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title))
      .value;

  testWidgets('loads on open and shows both settings', (tester) async {
    await pump(
      tester,
      const BackgroundSettingsState(loginItem: .enabled, confirmQuit: false),
    );
    verify(() => cubit.load()).called(1);
    expect(switchValue(tester, 'Start at login'), isTrue);
    expect(switchValue(tester, 'Ask before quitting'), isFalse);
    expect(find.textContaining('menu bar'), findsOneWidget);
  });

  testWidgets('toggles call the cubit', (tester) async {
    await pump(tester, const BackgroundSettingsState(loginItem: .disabled));
    await tester.tap(find.text('Start at login'));
    verify(() => cubit.setLaunchAtLogin(enabled: true)).called(1);
    await tester.tap(find.text('Ask before quitting'));
    verify(() => cubit.setConfirmQuit(enabled: false)).called(1);
  });

  testWidgets('not loaded yet or busy: the login switch is disabled', (
    tester,
  ) async {
    await pump(tester, const BackgroundSettingsState());
    await tester.tap(find.text('Start at login'));
    await pump(
      tester,
      const BackgroundSettingsState(loginItem: .disabled, busy: true),
    );
    await tester.tap(find.text('Start at login'));
    verifyNever(() => cubit.setLaunchAtLogin(enabled: any(named: 'enabled')));
  });

  testWidgets('blocked by the OS: says where, with a button (macOS)', (
    tester,
  ) async {
    await pump(
      tester,
      const BackgroundSettingsState(loginItem: .blockedBySystem),
    );
    expect(find.textContaining('Login Items'), findsOneWidget);
    await tester.tap(find.text('Open System Settings'));
    verify(() => cubit.openSystemSettings()).called(1);
  });

  testWidgets('blocked by the OS on Windows: Startup apps', (tester) async {
    await pump(
      tester,
      const BackgroundSettingsState(loginItem: .blockedBySystem),
      platform: .windows,
    );
    expect(find.textContaining('notification area'), findsOneWidget);
    expect(find.text('Open Startup apps'), findsOneWidget);
  });

  testWidgets('shows a failure', (tester) async {
    await pump(
      tester,
      const BackgroundSettingsState(
        loginItem: .disabled,
        failure: UnknownFailure('denied'),
      ),
    );
    expect(find.textContaining('denied'), findsOneWidget);
  });
}
