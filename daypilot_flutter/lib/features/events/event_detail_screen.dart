import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/repository_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/daypilot_page_shell.dart';
import '../../domain/models/event_record.dart';
import '../attendees/attendee_list_screen.dart';
import '../calendar/calendar_providers.dart';
import '../insights/insights_providers.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  static String _formatDateTime(
    BuildContext context,
    DateTime value, {
    required bool allDay,
  }) {
    final local = value.toLocal();
    final date = MaterialLocalizations.of(context).formatFullDate(local);
    if (allDay) return date;
    return '$date\n${TimeOfDay.fromDateTime(local).format(context)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.dp;
    final async = ref.watch(eventDetailProvider(eventId));
    return Scaffold(
      backgroundColor: colors.backgroundPrimary,
      appBar: AppBar(
        toolbarHeight: math.max(
          64.0,
          MediaQuery.textScalerOf(context).scale(20) * 1.3 + 20,
        ),
        leading: IconButton(
          tooltip: 'Back to agenda',
          onPressed: () => DayPilotPageShell.popOrFallback(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Event', style: TextStyle(fontSize: 20)),
        actions: [
          TextButton(
            onPressed: () => DayPilotPageShell.popOrFallback(context),
            child: const Text('Close'),
          ),
        ],
      ),
      body: SafeArea(
        child: async.when(
          loading: () => Center(
            child: Semantics(
              liveRegion: true,
              label: 'Loading event',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!MediaQuery.disableAnimationsOf(context)) ...[
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                    ],
                    const Text('Loading event…'),
                  ],
                ),
              ),
            ),
          ),
          error: (_, _) => _EventMessage(
            title: 'This event could not be loaded.',
            message: 'You can retry or close this page to return to your agenda.',
            onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
          ),
          data: (event) {
            if (event == null) {
              return const _EventMessage(
                title: 'Event not found.',
                message: 'It may have been removed. Close this page to return to your agenda.',
              );
            }
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        event.title.trim().isEmpty ? 'Untitled event' : event.title,
                        style: TextStyle(
                          fontSize: 26,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    if (event.allDay) ...[
                      const SizedBox(height: 8),
                      Text(
                        'All-day event',
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surfacePrimary,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.borderStrong),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _EventDetailValue(
                            icon: Icons.calendar_today_outlined,
                            label: 'Starts',
                            value: _formatDateTime(context, event.startsAt, allDay: event.allDay),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1),
                          ),
                          _EventDetailValue(
                            icon: Icons.schedule_rounded,
                            label: 'Ends',
                            value: _formatDateTime(context, event.endsAt, allDay: event.allDay),
                          ),
                          if (event.location != null && event.location!.trim().isNotEmpty) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(height: 1),
                            ),
                            _EventDetailValue(
                              icon: Icons.location_on_outlined,
                              label: 'Location',
                              value: event.location!,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => context.push('/events/$eventId/edit'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit time & details'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Change the date or time in the event editor.',
                      style: TextStyle(fontSize: 14, height: 1.5, color: colors.textSecondary),
                    ),
                    if (event.description != null && event.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(
                          'Notes',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        event.description!,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                    if (event.copyWarning != null && event.copyWarning!.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        event.copyWarning!,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (c) => AttendeeListScreen(eventId: eventId),
                          ),
                        );
                      },
                      icon: const Icon(Icons.people_outline_rounded),
                      label: const Text('Attendees & RSVP'),
                    ),
                    if (event.canDelete) ...[
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => _confirmDelete(context, ref, event),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Delete event'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    EventRecord event,
  ) async {
    if (!event.canDelete) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(eventRepositoryProvider).delete(eventId);
      if (!context.mounted) return;
      ref.invalidate(eventDetailProvider(eventId));
      ref.invalidate(calendarMonthEventsFamily);
      ref.invalidate(calendarWeekEventsFamily);
      ref.invalidate(calendarDayEventsFamily);
      ref.invalidate(latestInsightProvider);
      context.go('/home');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this event. Please try again.')),
      );
    }
  }
}

class _EventDetailValue extends StatelessWidget {
  const _EventDetailValue({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: colors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, color: colors.textSecondary)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventMessage extends StatelessWidget {
  const _EventMessage({required this.title, required this.message, this.onRetry});

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Text(message, style: Theme.of(context).textTheme.bodyLarge),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ],
    );
  }
}
