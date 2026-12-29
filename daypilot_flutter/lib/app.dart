import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/comfort_preferences_provider.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/founder_hub/founder_alert_host.dart';
import 'core/widgets/api_session_bootstrap.dart';
import 'core/widgets/nest_events_socket_listener.dart';
import 'core/widgets/notification_schedule_sync.dart';
import 'core/widgets/widget_snapshot_sync.dart';

/// Root widget: Nest session bootstrap + realtime listener wrap [MaterialApp.router].
class DayPilotApp extends ConsumerStatefulWidget {
  const DayPilotApp({super.key});

  @override
  ConsumerState<DayPilotApp> createState() => _DayPilotAppState();
}

class _DayPilotAppState extends ConsumerState<DayPilotApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAccessibilityFeatures() {
    // Also reacts to iOS Reduce Motion when the app remains open.
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final comfort = ref.watch(comfortPreferencesProvider);
    final accessibility =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
    final systemReduceMotion = accessibility.disableAnimations ||
        accessibility.reduceMotion ||
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    final reduceMotion = systemReduceMotion || comfort.reduceMotion;
    return ApiSessionBootstrap(
      child: NestEventsSocketListener(
        child: NotificationScheduleSync(
          child: WidgetSnapshotSync(
            child: MaterialApp.router(
              title: 'DayPilot',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(reduceMotion: reduceMotion),
              darkTheme: AppTheme.dark(reduceMotion: reduceMotion),
              themeMode: themeMode,
              themeAnimationDuration:
                  reduceMotion ? Duration.zero : kThemeAnimationDuration,
              routerConfig: router,
              builder: (context, child) {
                final media = applyComfortPreferences(
                  MediaQuery.of(context),
                  comfort,
                  systemReduceMotion: systemReduceMotion,
                );
                return MediaQuery(
                  data: media,
                  child: FounderAlertHost(
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

