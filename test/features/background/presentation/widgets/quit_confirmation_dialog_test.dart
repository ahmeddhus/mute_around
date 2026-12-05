import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mute_around/features/background/presentation/widgets/quit_confirmation_dialog.dart';

void main() {
  Future<Future<QuitAnswer?>> open(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final answer = QuitConfirmationDialog.show(context);
    await tester.pumpAndSettle();
    return answer;
  }

  testWidgets('explains the silence; Quit answers quit', (tester) async {
    final answer = await open(tester);
    expect(find.text('Quit Mute Around?'), findsOneWidget);
    expect(find.textContaining('will hear silence'), findsOneWidget);
    await tester.tap(find.text('Quit'));
    await tester.pumpAndSettle();
    expect(await answer, (quit: true, dontAskAgain: false));
  });

  testWidgets("Don't ask again is passed along", (tester) async {
    final answer = await open(tester);
    await tester.tap(find.text("Don't ask again"));
    await tester.pump();
    await tester.tap(find.text('Quit'));
    await tester.pumpAndSettle();
    expect(await answer, (quit: true, dontAskAgain: true));
  });

  testWidgets('Keep running answers keep running', (tester) async {
    final answer = await open(tester);
    await tester.tap(find.text('Keep running'));
    await tester.pumpAndSettle();
    expect(await answer, (quit: false, dontAskAgain: false));
  });
}
