import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mute_around/core/platform.dart';
import 'package:mute_around/features/background/presentation/bloc/background_settings_cubit.dart';

/// Settings: start at login and ask before quitting. Reads the
/// route-scoped [BackgroundSettingsCubit] and loads it on open.
class BackgroundSettingsPage extends StatefulWidget {
  const BackgroundSettingsPage({super.key});

  @override
  State<BackgroundSettingsPage> createState() => _BackgroundSettingsPageState();
}

class _BackgroundSettingsPageState extends State<BackgroundSettingsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<BackgroundSettingsCubit>();
    unawaited(cubit.load());
    // Back from System Settings / Task Manager: the login item may have
    // changed there.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(cubit.load()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = context.read<HostInfo>().platform;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<BackgroundSettingsCubit, BackgroundSettingsState>(
        builder: (context, state) {
          final cubit = context.read<BackgroundSettingsCubit>();
          final loginItem = state.loginItem;
          final failure = state.failure;
          return ListView(
            padding: const .all(16),
            children: [
              SwitchListTile(
                title: const Text('Start at login'),
                subtitle: Text(
                  'Opens hidden in the ${trayName(platform)} when you log '
                  'in, so the Mute Around microphone works in meetings '
                  'without opening the app first.',
                ),
                value: loginItem != null && loginItem != .disabled,
                onChanged: loginItem == null || state.busy
                    ? null
                    : (on) => cubit.setLaunchAtLogin(enabled: on),
              ),
              if (loginItem == .blockedBySystem)
                _BlockedBySystem(
                  platform: platform,
                  onOpen: cubit.openSystemSettings,
                ),
              SwitchListTile(
                title: const Text('Ask before quitting'),
                subtitle: const Text(
                  'Apps using the Mute Around microphone hear silence '
                  'while Mute Around is not running.',
                ),
                value: state.confirmQuit,
                onChanged: (on) => cubit.setConfirmQuit(enabled: on),
              ),
              if (failure != null)
                Padding(
                  padding: const .symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    "Couldn't change this setting. (${failure.detail})",
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Where the app's icon lives while its window is hidden.
  static String trayName(HostPlatform platform) => switch (platform) {
    .macos => 'menu bar',
    .windows => 'notification area',
  };
}

/// Explains that the OS is blocking the login item, with a way there.
class _BlockedBySystem extends StatelessWidget {
  const _BlockedBySystem({required this.platform, required this.onOpen});

  final HostPlatform platform;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final (where, button) = switch (platform) {
      .macos => (
        'System Settings → General → Login Items',
        'Open System Settings',
      ),
      .windows => ('Settings → Apps → Startup', 'Open Startup apps'),
    };
    return ListTile(
      leading: Icon(
        Icons.warning_amber,
        color: Theme.of(context).colorScheme.error,
      ),
      title: Text('Mute Around is turned off in $where.'),
      subtitle: Align(
        alignment: .centerLeft,
        child: Padding(
          padding: const .only(top: 8),
          child: FilledButton.tonal(onPressed: onOpen, child: Text(button)),
        ),
      ),
    );
  }
}
