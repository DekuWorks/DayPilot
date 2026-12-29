import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/models/event_record.dart';
import '../../calendar/calendar_chip_color.dart';

/// A real event's title and local time stay readable at larger text sizes.
/// Calendar colour is decorative; the title and time carry the information.
class TodayAgendaEventCard extends StatelessWidget {
  const TodayAgendaEventCard({
    super.key,
    required this.event,
    required this.onOpen,
  });

  final EventRecord event;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    final chip = calendarChipStyleFor(
      calendarColor: event.calendarColor,
      externalCalendarId: event.externalCalendarId,
      calendarId: event.calendarId,
      source: event.source,
    );
    final title = event.title.trim().isEmpty ? 'Untitled event' : event.title;
    final time = event.allDay
        ? 'All day'
        : '${TimeOfDay.fromDateTime(event.startsAt.toLocal()).format(context)} – '
              '${TimeOfDay.fromDateTime(event.endsAt.toLocal()).format(context)}';
    final location = event.location?.trim();
    return Semantics(
      button: true,
      label: '$title. $time${location == null || location.isEmpty ? '' : '. $location'}',
      hint: 'Open event details',
      onTap: onOpen,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: colors.surfacePrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.borderStrong),
          ),
          child: InkWell(
            onTap: onOpen,
            borderRadius: BorderRadius.circular(16),
            splashFactory: MediaQuery.disableAnimationsOf(context)
                ? NoSplash.splashFactory
                : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4,
                    height: 48,
                    decoration: BoxDecoration(
                      color: chip.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        if (location != null && location.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            location,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                    size: 24,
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

/// The day buttons keep a minimum 48-point target. The strip scrolls when
/// seven readable buttons cannot fit; the selected day stays in view.
class TodayDateStrip extends StatefulWidget {
  const TodayDateStrip({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  State<TodayDateStrip> createState() => _TodayDateStripState();
}

class _TodayDateStripState extends State<TodayDateStrip> {
  final _controller = ScrollController();
  double? _previousItemWidth;
  double? _previousViewportWidth;
  DateTime? _previousSelection;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      widget.selected.year,
      widget.selected.month,
      widget.selected.day,
    );
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(
          selected.year,
          selected.month,
          selected.day - selected.weekday + 1 + i,
        ),
    ];
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = math.max(
          math.max(48.0, scaler.scale(14) * 3 + 12),
          (constraints.maxWidth - 6 * 6) / 7,
        );
        if (_previousItemWidth != itemWidth ||
            _previousViewportWidth != constraints.maxWidth ||
            _previousSelection != selected) {
          _previousItemWidth = itemWidth;
          _previousViewportWidth = constraints.maxWidth;
          _previousSelection = selected;
          final viewportWidth = constraints.maxWidth;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_controller.hasClients) return;
            final centered =
                (selected.weekday - 1) * (itemWidth + 6) -
                (viewportWidth - itemWidth) / 2;
            _controller.jumpTo(
              centered.clamp(0.0, _controller.position.maxScrollExtent).toDouble(),
            );
          });
        }
        return SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Semantics(
                  button: true,
                  selected: days[i] == selected,
                  label: '${DateFormat('EEEE, d MMMM').format(days[i])}'
                      '${days[i] == today ? ', today' : ''}',
                  onTap: () => widget.onSelect(days[i]),
                  excludeSemantics: true,
                  child: Material(
                    color: days[i] == selected
                        ? colors.accent
                        : colors.surfacePrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: days[i] == selected
                            ? colors.accent
                            : colors.borderSubtle,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => widget.onSelect(days[i]),
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: itemWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            children: [
                              Text(
                                DateFormat('E').format(days[i]),
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.3,
                                  color: days[i] == selected
                                      ? colors.textInverse
                                      : colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${days[i].day}',
                                style: TextStyle(
                                  fontSize: 17,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: days[i] == selected
                                      ? colors.textInverse
                                      : colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Secondary information stays discoverable without competing with the agenda.
class TodayDisclosure extends StatefulWidget {
  const TodayDisclosure({
    super.key,
    required this.title,
    required this.description,
    required this.child,
    this.initiallyExpanded = false,
  });

  final String title;
  final String description;
  final Widget child;
  final bool initiallyExpanded;

  @override
  State<TodayDisclosure> createState() => _TodayDisclosureState();
}

class _TodayDisclosureState extends State<TodayDisclosure> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  void didUpdateWidget(covariant TodayDisclosure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initiallyExpanded != widget.initiallyExpanded) {
      _expanded = widget.initiallyExpanded;
    }
  }

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Material(
      color: colors.surfacePrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: widget.title,
            value: _expanded ? 'Expanded' : 'Collapsed',
            hint: widget.description,
            onTap: _toggle,
            excludeSemantics: true,
            child: InkWell(
              onTap: _toggle,
              borderRadius: BorderRadius.circular(16),
              splashFactory: MediaQuery.disableAnimationsOf(context)
                  ? NoSplash.splashFactory
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.description,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: widget.child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
