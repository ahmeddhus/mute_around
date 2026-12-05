import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mute_around/features/background/data/datasources/login_item_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(ChannelLoginItemDataSource.channel, (
      call,
    ) async {
      calls.add(call);
      return switch (call.method) {
        'loginItemStatus' => 'enabled',
        'setLoginItemEnabled' =>
          call.arguments == true ? 'enabled' : 'disabled',
        'launchedAtLogin' => true,
        'openLoginItemSettings' => null,
        _ => throw MissingPluginException(),
      };
    });
  });

  tearDown(
    () => messenger.setMockMethodCallHandler(
      ChannelLoginItemDataSource.channel,
      null,
    ),
  );

  test('speaks the runner channel contract', () async {
    final source = ChannelLoginItemDataSource();
    expect(await source.status(), 'enabled');
    expect(await source.setEnabled(enabled: false), 'disabled');
    expect(await source.launchedAtLogin(), isTrue);
    await source.openSystemSettings();
    expect(calls.map((c) => (c.method, c.arguments)), [
      ('loginItemStatus', null),
      ('setLoginItemEnabled', false),
      ('launchedAtLogin', null),
      ('openLoginItemSettings', null),
    ]);
  });

  test('no runner implementation → MissingPluginException', () async {
    messenger.setMockMethodCallHandler(
      ChannelLoginItemDataSource.channel,
      null,
    );
    expect(
      ChannelLoginItemDataSource().status(),
      throwsA(isA<MissingPluginException>()),
    );
  });
}
