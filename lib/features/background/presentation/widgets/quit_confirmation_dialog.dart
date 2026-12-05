import 'package:material_ui/material_ui.dart';

/// The user's answer to [QuitConfirmationDialog]; `null` (dismissed) means
/// keep running.
typedef QuitAnswer = ({bool quit, bool dontAskAgain});

/// Asks before quitting while processing: once Mute Around quits, meeting
/// apps using its microphone hear silence.
class QuitConfirmationDialog extends StatefulWidget {
  const QuitConfirmationDialog({super.key});

  /// Shows the dialog above [context]'s navigator.
  static Future<QuitAnswer?> show(BuildContext context) =>
      showDialog<QuitAnswer>(
        context: context,
        builder: (_) => const QuitConfirmationDialog(),
      );

  @override
  State<QuitConfirmationDialog> createState() => _QuitConfirmationDialogState();
}

class _QuitConfirmationDialogState extends State<QuitConfirmationDialog> {
  bool _dontAskAgain = false;

  void _answer({required bool quit}) => Navigator.of(
    context,
  ).pop<QuitAnswer>((quit: quit, dontAskAgain: _dontAskAgain));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Quit Mute Around?'),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          const Text(
            'Apps using the Mute Around microphone (Zoom, Slack, Teams…) '
            'will hear silence until you open Mute Around again.\n\n'
            'Closing the window keeps it running in the background instead.',
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: .zero,
            controlAffinity: .leading,
            title: const Text("Don't ask again"),
            value: _dontAskAgain,
            onChanged: (on) => setState(() => _dontAskAgain = on ?? false),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => _answer(quit: false),
          child: const Text('Keep running'),
        ),
        FilledButton(
          onPressed: () => _answer(quit: true),
          child: const Text('Quit'),
        ),
      ],
    );
  }
}
