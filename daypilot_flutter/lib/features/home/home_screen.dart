import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/config/daypilot_env.dart';
import '../../core/providers/api_session_sync_provider.dart';
import '../../core/providers/bootstrap_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/comfort_preferences_provider.dart';
import '../../core/widgets/profile_avatar.dart';
import '../calendar/calendar_providers.dart';
import '../calendar/empty_schedule_hint.dart';
import '../founder_hub/founder_hub_home_button.dart';
import '../profile/profile_providers.dart';
import '../tasks/tasks_screen.dart';
import 'today_providers.dart';
import 'today_summary.dart';
import 'widgets/today_agenda_widgets.dart';

/// Agenda first, with the same live events, tasks and focus-session sources.
/// Secondary counts and tools stay available through labelled disclosures.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late DateTime _selected = _dateOnly(DateTime.now());
  final Set<String> _savingTasks = {};

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'Good evening';
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  bool get _isToday => _selected == _dateOnly(DateTime.now());

  Future<void> _toggleTask(TaskRow task) async {
    if (_savingTasks.contains(task.id)) return;
    setState(() => _savingTasks.add(task.id));
    try {
      final done = task.isDone;
      await ref
          .read(supabaseClientProvider)
          .from('tasks')
          .update({
            'status': done ? 'pending' : 'completed',
            'completed_at': done ? null : DateTime.now().toIso8601String(),
          })
          .eq('id', task.id);
      if (mounted) ref.invalidate(tasksListProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update this task. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingTasks.remove(task.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    final comfort = ref.watch(comfortPreferencesProvider);
    final profile = ref.watch(currentProfileProvider);
    final user = ref.watch(supabaseClientProvider).auth.currentUser;
    final events = ref.watch(calendarDayEventsFamily(_selected));
    final tasks = ref.watch(tasksListProvider);
    final focus = ref.watch(todayFocusSecondsProvider);
    final sync = ref.watch(apiSessionSyncProvider);

    final firstName = profile.maybeWhen(
      data: (p) => profileGreetingFirstName(p, user?.userMetadata),
      orElse: () => profileGreetingFirstName(null, user?.userMetadata),
    );
    final avatarUrl = profile.maybeWhen(
      data: (p) => resolveAvatarUrl(p, user),
      orElse: () => authMetadataAvatarUrl(user),
    );
    final summary = tasks.maybeWhen(
      data: (rows) => summariseTodayTasks(rows, DateTime.now()),
      orElse: () => null,
    );
    final taskCard = tasks.when(
      loading: () => const _StatValue.loading(),
      error: (_, _) => const _StatValue.unavailable(),
      data: (_) => _StatValue.ready('${summary!.openToday}'),
    );
    final eventCard = events.when(
      loading: () => const _StatValue.loading(),
      error: (_, _) => const _StatValue.unavailable(),
      data: (rows) => _StatValue.ready('${rows.length}'),
    );
    final focusCard = focus.when(
      loading: () => const _StatValue.loading(),
      error: (_, _) => const _StatValue.unavailable(),
      data: (secs) => _StatValue.ready(_formatFocus(secs)),
    );
    final nothingPlanned =
        _isToday &&
        events.maybeWhen(data: (rows) => rows.isEmpty, orElse: () => false) &&
        summary != null &&
        summary.openToday == 0;

    return Scaffold(
      backgroundColor: colors.backgroundPrimary,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(tasksListProvider);
                ref.invalidate(todayFocusSecondsProvider);
                ref.invalidate(calendarDayEventsFamily(_selected));
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Today',
                            style: TextStyle(
                              fontSize: 30,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Settings',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () => context.push('/settings'),
                        icon: const Icon(Icons.settings_outlined),
                        color: colors.textSecondary,
                      ),
                      IconButton(
                        tooltip: 'Profile',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () => context.push('/profile'),
                        icon: ProfileAvatar(
                          initials: profileInitials(firstName),
                          imageUrl: avatarUrl,
                          radius: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_greeting()}, $firstName',
                    style: TextStyle(fontSize: 16, height: 1.4, color: colors.textSecondary),
                  ),
                  const SizedBox(height: 18),
                  _SectionTitle(
                    title: 'Your agenda',
                    actionLabel: 'Calendar',
                    onAction: () => context.go('/calendar'),
                  ),
                  Text(
                    DateFormat('EEEE, d MMMM').format(_selected),
                    style: TextStyle(fontSize: 16, height: 1.4, color: colors.textSecondary),
                  ),
                  if (!_isToday)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _selected = _dateOnly(DateTime.now())),
                        icon: const Icon(Icons.today_outlined),
                        label: const Text('Back to today'),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TodayDateStrip(
                    selected: _selected,
                    onSelect: (day) => setState(() => _selected = day),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => context.push('/events/new'),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create event'),
                  ),
                  if (DayPilotEnv.hasDaypilotApi && sync.showDashboardBanner) ...[
                    const SizedBox(height: 12),
                    _MessagePanel(
                      title: 'Calendar sync is not ready yet.',
                      message: 'Your events will load after DayPilot accepts this sign-in.',
                      actionLabel: 'Retry sync',
                      onAction: () => ref.read(apiSessionSyncProvider.notifier).sync(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  events.when(
                    loading: () => const _LoadingPanel(label: 'Loading your agenda'),
                    error: (_, _) => _MessagePanel(
                      title: 'Your agenda could not be loaded.',
                      message: 'Your saved events have not been changed.',
                      actionLabel: 'Try again',
                      onAction: () => ref.invalidate(calendarDayEventsFamily(_selected)),
                    ),
                    data: (rows) => rows.isEmpty
                        ? _MessagePanel(
                            title: _isToday ? 'No events today.' : 'No events on this day.',
                            message: 'Add an event whenever you are ready.',
                          )
                        : Column(
                            children: [
                              for (final event in rows)
                                TodayAgendaEventCard(
                                  event: event,
                                  onOpen: () => context.push('/events/${event.id}'),
                                ),
                            ],
                          ),
                  ),
                  if (nothingPlanned) ...[
                    const SizedBox(height: 12),
                    _PlanPrompt(userId: user?.id),
                  ],
                  const SizedBox(height: 18),
                  TodayDisclosure(
                    title: 'Tasks for today',
                    description: 'View tasks and mark them complete',
                    initiallyExpanded: !comfort.calmLayout,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => context.go('/tasks'),
                            child: const Text('See all tasks'),
                          ),
                        ),
                        tasks.when(
                          loading: () => const _LoadingPanel(
                            label: 'Loading your tasks',
                          ),
                          error: (_, _) => _MessagePanel(
                            title: 'Your tasks could not be loaded.',
                            message: 'You can try again when you are ready.',
                            actionLabel: 'Try again',
                            onAction: () => ref.invalidate(tasksListProvider),
                          ),
                          data: (_) => summary!.todayTasks.isEmpty
                              ? const _MessagePanel(
                                  title: 'No tasks for today.',
                                  message: 'Your task list is ready when you need it.',
                                )
                              : Column(
                                  children: [
                                    for (final task in summary.todayTasks.take(6))
                                      _TaskRowTile(
                                        task: task,
                                        saving: _savingTasks.contains(task.id),
                                        onToggle: () => _toggleTask(task),
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TodayDisclosure(
                    title: 'Day summary',
                    description: 'Events, tasks and focus time',
                    initiallyExpanded: !comfort.calmLayout,
                    child: Column(
                      children: [
                        _StatCard(
                          label: 'Tasks left today',
                          icon: Icons.check_circle_outline_rounded,
                          value: taskCard,
                        ),
                        const SizedBox(height: 8),
                        _StatCard(
                          label: _isToday
                              ? 'Events today'
                              : 'Events, ${DateFormat('d MMM').format(_selected)}',
                          icon: Icons.calendar_today_rounded,
                          value: eventCard,
                        ),
                        const SizedBox(height: 8),
                        _StatCard(
                          label: 'Focus time today',
                          icon: Icons.timelapse_rounded,
                          value: focusCard,
                        ),
                        const SizedBox(height: 8),
                        _RingCard(
                          summary: summary,
                          failed: tasks.hasError,
                          loading: tasks.isLoading,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TodayDisclosure(
                    title: 'More tools',
                    description: 'Booking links, Pilot Brief, and more',
                    initiallyExpanded: !comfort.calmLayout,
                    child: Column(
                      children: [
                        _QuickLink(
                          icon: Icons.link_rounded,
                          label: 'Booking links',
                          onTap: () => context.push('/booking-links'),
                        ),
                        _QuickLink(
                          icon: Icons.auto_awesome_outlined,
                          label: 'Pilot Brief',
                          onTap: () => context.push('/insights/brief'),
                        ),
                        _QuickLink(
                          icon: Icons.accessibility_new_rounded,
                          label: 'Display & comfort',
                          onTap: () => context.push('/settings/accessibility'),
                        ),
                        _QuickLink(
                          icon: Icons.notifications_outlined,
                          label: 'Notifications',
                          onTap: () => context.push('/notifications'),
                        ),
                        _QuickLink(
                          icon: Icons.person_outline_rounded,
                          label: 'Profile',
                          onTap: () => context.push('/profile'),
                        ),
                        const SizedBox(height: 8),
                        const FounderHubHomeButton(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _formatFocus(int seconds) {
  if (seconds <= 0) return 'None yet';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h == 0) return '${m}m';
  return '${h}h ${m}m';
}

class _StatValue {
  const _StatValue._(this.text);
  const _StatValue.loading() : this._('Loading');
  const _StatValue.unavailable() : this._('Unavailable');
  const _StatValue.ready(String text) : this._(text);

  final String text;
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfacePrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: child,
    );
  }
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(message, style: TextStyle(fontSize: 14, height: 1.5, color: colors.textSecondary)),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Semantics(
        liveRegion: true,
        label: label,
        excludeSemantics: true,
        child: Row(
          children: [
            if (!MediaQuery.disableAnimationsOf(context)) ...[
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 16, color: context.dp.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.icon, required this.value});

  final String label;
  final IconData icon;
  final _StatValue value;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Semantics(
      label: '$label: ${value.text}',
      excludeSemantics: true,
      child: _Panel(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: colors.textSecondary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value.text,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard({required this.summary, required this.failed, required this.loading});

  final TodayTaskSummary? summary;
  final bool failed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    final s = summary;
    final text = loading
        ? 'Loading'
        : failed || s == null
        ? 'Unavailable'
        : s.dueTotal == 0
        ? 'None due'
        : '${s.doneToday} of ${s.dueTotal}';
    return Semantics(
      label: 'Tasks done today: $text',
      excludeSemantics: true,
      child: _Panel(
        child: Row(
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                value: s?.fraction ?? 0,
                strokeWidth: 4,
                backgroundColor: colors.borderSubtle,
                color: colors.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tasks done today',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.actionLabel, required this.onAction});

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 18,
                height: 1.35,
                fontWeight: FontWeight.w700,
                color: context.dp.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _TaskRowTile extends StatelessWidget {
  const _TaskRowTile({required this.task, required this.saving, required this.onToggle});

  final TaskRow task;
  final bool saving;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    final done = task.isDone;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surfacePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.borderSubtle),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: task.title,
                value: saving ? 'Saving' : null,
                checked: done,
                enabled: !saving,
                onTap: saving ? null : onToggle,
                excludeSemantics: true,
                child: IconButton(
                  tooltip: done ? 'Mark as not done' : 'Mark as done',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: saving ? null : onToggle,
                  icon: Icon(
                    done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: done ? colors.accent : colors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => context.push('/tasks/${task.id}'),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                            decoration: done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          saving ? 'Saving…' : '${task.priority} priority',
                          style: TextStyle(
                            fontSize: 14,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: Icon(icon, color: colors.textSecondary),
      title: Text(label, style: TextStyle(fontSize: 16, color: colors.textPrimary)),
      trailing: Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
      onTap: onTap,
    );
  }
}

class _PlanPrompt extends ConsumerStatefulWidget {
  const _PlanPrompt({required this.userId});

  final String? userId;

  @override
  ConsumerState<_PlanPrompt> createState() => _PlanPromptState();
}

class _PlanPromptState extends ConsumerState<_PlanPrompt> {
  static String _key(String userId) => 'today_plan_prompt_dismissed_$userId';

  late bool _hidden;

  @override
  void initState() {
    super.initState();
    final id = widget.userId;
    _hidden = id == null || ref.read(sharedPreferencesProvider).getBool(_key(id)) == true;
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    return EmptyScheduleHint(
      compact: true,
      title: 'Nothing planned for today.',
      body: 'Add a task, or connect a calendar to include your existing commitments.',
      primaryLabel: 'Add a task',
      onPrimary: () => context.go('/tasks'),
      secondaryLabel: 'Connect a calendar',
      onSecondary: () => context.push('/sync'),
      dismissLabel: 'Not now',
      onDismiss: () async {
        await ref.read(sharedPreferencesProvider).setBool(_key(widget.userId!), true);
        if (mounted) setState(() => _hidden = true);
      },
    );
  }
}
