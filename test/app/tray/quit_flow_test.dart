import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mute_around/app/tray/quit_flow.dart';
import 'package:mute_around/app/tray/window_behavior.dart';
import 'package:mute_around/features/background/presentation/widgets/quit_confirmation_dialog.dart';
import 'package:mute_around/features/pipeline/domain/usecases/set_ui_visible.dart';

import 'window_behavior_test.dart' show FakeWindow;

class MockSetUiVisible extends Mock implements SetUiVisible {}

void main() {
  late FakeWindow window;
  late bool processing;
  late bool shouldConfirm;
  late QuitAnswer? answer;
  late int asked;
  late int stoppedConfirming;
  late int exits;
  late QuitFlow flow;

  setUp(() {
    window = FakeWindow();
    final visible = MockSetUiVisible();
    when(() => visible(visible: any(named: 'visible'))).thenReturn(null);
    processing = true;
    shouldConfirm = true;
    answer = (quit: true, dontAskAgain: false);
    asked = stoppedConfirming = exits = 0;
    flow = QuitFlow(
      window: WindowBehavior(window, visible),
      isProcessing: () => processing,
      shouldConfirm: () async => shouldConfirm,
      confirm: () async {
        asked++;
        return answer;
      },
      stopConfirming: () async => stoppedConfirming++,
      exit: () async => exits++,
    );
  });

  test('not processing: quits without asking', () async {
    processing = false;
    await flow.quit();
    expect((asked, exits), (0, 1));
    expect(window.calls, isEmpty);
  });

  test('asking turned off: quits without asking', () async {
    shouldConfirm = false;
    await flow.quit();
    expect((asked, exits), (0, 1));
  });

  test('processing: shows the window, asks, then quits', () async {
    await flow.quit();
    expect(window.calls, ['show']);
    expect((asked, stoppedConfirming, exits), (1, 0, 1));
  });

  test("Don't ask again is remembered before quitting", () async {
    answer = (quit: true, dontAskAgain: true);
    await flow.quit();
    expect((stoppedConfirming, exits), (1, 1));
  });

  test(
    'Keep running: no exit; a hidden window goes back to the tray',
    () async {
      answer = (quit: false, dontAskAgain: true);
      await flow.quit();
      expect(window.calls, ['show', 'hide']);
      expect((stoppedConfirming, exits), (0, 0));
    },
  );

  test('Keep running with the window already open leaves it open', () async {
    window.visible = true;
    answer = null;
    await flow.quit();
    expect(window.calls, ['show']);
    expect(exits, 0);
  });

  test('a second Quit while asking is ignored', () async {
    await Future.wait([flow.quit(), flow.quit()]);
    expect((asked, exits), (1, 1));
  });
}
