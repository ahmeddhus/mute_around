import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:material_ui/material_ui.dart';
import 'package:mute_around/app/app.dart';
import 'package:mute_around/app/di.dart';
import 'package:mute_around/app/licenses.dart';
import 'package:mute_around/app/tray/desktop_shell.dart';
import 'package:mute_around/app/tray/desktop_window.dart';
import 'package:mute_around/app/tray/tray_host.dart';
import 'package:mute_around/core/app_version.dart';
import 'package:mute_around/core/result.dart';
import 'package:mute_around/features/background/domain/usecases/apply_launch_at_login_default.dart';
import 'package:nativeapi/nativeapi.dart' show AppInfo;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  registerNativeLicenses();
  // Development builds don't register themselves as login items.
  if (kReleaseMode) unawaited(_applyLaunchAtLoginDefault());
  final info = AppInfo.instance;
  final version = [info.getVersion(), info.getBuildNumber()].nonNulls;
  runApp(
    MuteAround(
      createPipelineBloc: getIt.call,
      createSetupCubit: getIt.call,
      createLevelsCubit: getIt.call,
      createDiagnosticsCubit: getIt.call,
      createBackgroundSettingsCubit: getIt.call,
      appVersion: AppVersion(version.isEmpty ? 'unknown' : version.join('+')),
      stopPipeline: getIt(),
      flushSettings: getIt(),
      hostInfo: getIt(),
      shell: DesktopShell(
        tray: NativeTrayHost(),
        window: NativeDesktopWindow(),
        setUiVisible: getIt(),
        wasLaunchedAtLogin: getIt(),
        getConfirmQuit: getIt(),
        setConfirmQuit: getIt(),
      ),
    ),
  );
}

Future<void> _applyLaunchAtLoginDefault() async {
  final apply = getIt<ApplyLaunchAtLoginDefault>();
  if (await apply() case Err(:final failure)) {
    log('Could not turn on launch at login: $failure', name: 'mute_around');
  }
}
