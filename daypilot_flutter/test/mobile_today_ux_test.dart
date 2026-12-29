import 'package:daypilot_flutter/core/theme/app_theme.dart';
import 'package:daypilot_flutter/domain/models/event_record.dart';
import 'package:daypilot_flutter/features/home/widgets/today_agenda_widgets.dart';
import 'package:daypilot_flutter/features/shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(
  Widget child, {
  double textScale = 1,
  bool reduceMotion = false,
}) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      extensions: const [DayPilotScheme.dark],
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: reduceMotion,
      ),
      child: child!,
    ),
    home: child,
  );
}

void _phoneSize(WidgetTester tester, {double width = 320}) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('navigation exposes selected tab and generous tap targets', (
    tester,
  ) async {
    _phoneSize(tester, width: 390);
    final semantics = tester.ensureSemantics();
    try {
      int? destination;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: CapsuleTabBar(
              selectedIndex: 1,
              onDestinationSelected: (index) => destination = index,
            ),
          ),
        ),
      );

      for (final entry in kAppShellDestinations) {
        final finder = find.bySemanticsLabel(entry.label);
        expect(
          tester.getSemantics(finder),
          isSemantics(
            label: entry.label,
            isButton: true,
            hasTapAction: true,
            isSelected: entry.label == 'Calendar',
          ),
        );
        final size = tester.getSize(finder);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      await tester.tap(find.text('Tasks'));
      expect(destination, 2);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('navigation reflows at 200 percent text on a narrow phone', (
    tester,
  ) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: const Text('Agenda content'),
          bottomNavigationBar: CapsuleTabBar(
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
        textScale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    for (final destination in kAppShellDestinations) {
      expect(find.text(destination.label).hitTestable(), findsOneWidget);
    }
    expect(
      tester.getTopLeft(find.text('Tasks')).dy,
      greaterThan(tester.getTopLeft(find.text('Today')).dy),
    );
    final content = tester.getRect(find.text('Agenda content'));
    final bar = tester.getRect(find.byType(CapsuleTabBar));
    expect(content.bottom, lessThan(bar.top));
  });

  testWidgets('long agenda titles and locations wrap and remain actionable', (
    tester,
  ) async {
    _phoneSize(tester);
    final semantics = tester.ensureSemantics();
    try {
      var opened = false;
      const title = 'Project planning with the accessibility research team';
      final event = EventRecord(
        id: 'event-1',
        title: title,
        startsAt: DateTime(2026, 12, 29, 11),
        endsAt: DateTime(2026, 12, 29, 12),
        location: 'Main campus, room 201',
      );
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: TodayAgendaEventCard(
                event: event,
                onOpen: () => opened = true,
              ),
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(title), findsOneWidget);
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^Project planning')),
      );
      expect(node.label, contains(title));
      expect(node.label, contains('Main campus, room 201'));
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      await tester.tap(find.text(title));
      expect(opened, isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('all-day agenda labels do not announce misleading clock times', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: TodayAgendaEventCard(
              event: EventRecord(
                id: 'all-day',
                title: 'Campus orientation',
                startsAt: DateTime(2026, 12, 29),
                endsAt: DateTime(2026, 12, 30),
                allDay: true,
              ),
              onOpen: () {},
            ),
          ),
        ),
      );
      expect(find.text('All day'), findsOneWidget);
      final node = tester.getSemantics(
        find.bySemanticsLabel('Campus orientation. All day'),
      );
      expect(node, isSemantics(isButton: true, hasTapAction: true));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('date strip keeps selected dates and large labels usable', (
    tester,
  ) async {
    _phoneSize(tester);
    final semantics = tester.ensureSemantics();
    try {
      DateTime? picked;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: TodayDateStrip(
                selected: DateTime(2026, 12, 29),
                onSelect: (date) => picked = date,
              ),
            ),
          ),
          textScale: 2,
        ),
      );
      await tester.pump();
      final selected = find.bySemanticsLabel(RegExp('^Tuesday, 29 December'));
      expect(
        tester.getSemantics(selected),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true),
      );
      expect(tester.getSize(selected).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(selected).height, greaterThanOrEqualTo(48));
      await tester.ensureVisible(find.text('Wed'));
      await tester.tap(find.text('Wed'));
      expect(picked, DateTime(2026, 12, 30));
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('secondary tools can be opened with reduced motion enabled', (
    tester,
  ) async {
    _phoneSize(tester);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _app(
          const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: TodayDisclosure(
                title: 'More tools',
                description: 'Booking links and more',
                child: Text('Booking links'),
              ),
            ),
          ),
          textScale: 2,
          reduceMotion: true,
        ),
      );
      expect(find.text('Booking links'), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('More tools')).value,
        'Collapsed',
      );
      await tester.tap(find.text('More tools'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Booking links').hitTestable(), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('More tools')).value,
        'Expanded',
      );
      await tester.tap(find.text('More tools'));
      await tester.pump();
      expect(find.text('Booking links'), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}
