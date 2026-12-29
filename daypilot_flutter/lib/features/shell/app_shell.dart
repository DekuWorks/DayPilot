import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';

class AppShellDestination {
  const AppShellDestination({
    required this.icon,
    required this.selected,
    required this.label,
  });

  final IconData icon;
  final IconData selected;
  final String label;
}

/// Keep these four destinations stable. Secondary tools remain on Today.
const kAppShellDestinations = [
  AppShellDestination(
    icon: Icons.home_outlined,
    selected: Icons.home_rounded,
    label: 'Today',
  ),
  AppShellDestination(
    icon: Icons.calendar_month_outlined,
    selected: Icons.calendar_month_rounded,
    label: 'Calendar',
  ),
  AppShellDestination(
    icon: Icons.check_circle_outline_rounded,
    selected: Icons.check_circle_rounded,
    label: 'Tasks',
  ),
  AppShellDestination(
    icon: Icons.bar_chart_outlined,
    selected: Icons.bar_chart_rounded,
    label: 'Insights',
  ),
];

const kCapsuleBarHeight = 72.0;
const kCapsuleBottomGap = 8.0;
const kCapsuleHorizontalInset = 12.0;

/// Useful to overlays that need the navigation height. The shell itself uses
/// bottomNavigationBar, so scrolling content never sits behind the controls.
double capsuleNavReserve(BuildContext context) {
  final geometry = _TabGeometry.measure(
    context,
    MediaQuery.sizeOf(context).width - kCapsuleHorizontalInset * 2 - 8,
  );
  return geometry.height +
      8 +
      kCapsuleBottomGap +
      math.max(kCapsuleBottomGap, MediaQuery.paddingOf(context).bottom);
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.dp.backgroundPrimary,
      body: navigationShell,
      bottomNavigationBar: CapsuleTabBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

/// Solid surfaces keep labels stable over every page. At large text sizes the
/// same four destinations reflow instead of shrinking the text.
class CapsuleTabBar extends StatelessWidget {
  const CapsuleTabBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        kCapsuleHorizontalInset,
        kCapsuleBottomGap,
        kCapsuleHorizontalInset,
        kCapsuleBottomGap,
      ),
      child: Material(
        color: colors.surfacePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colors.borderStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final geometry = _TabGeometry.measure(
                context,
                constraints.maxWidth,
              );
              return Wrap(
                children: [
                  for (var i = 0; i < kAppShellDestinations.length; i++)
                    SizedBox(
                      width: constraints.maxWidth / geometry.columns,
                      height: geometry.rowHeight,
                      child: _CapsuleTab(
                        destination: kAppShellDestinations[i],
                        index: i,
                        selected: i == selectedIndex,
                        onTap: () => onDestinationSelected(i),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TabGeometry {
  const _TabGeometry({required this.columns, required this.rowHeight});

  final int columns;
  final double rowHeight;

  double get height => rowHeight * (kAppShellDestinations.length / columns);

  static _TabGeometry measure(BuildContext context, double width) {
    var textWidth = 0.0;
    var textHeight = 0.0;
    for (final destination in kAppShellDestinations) {
      final painter = TextPainter(
        text: TextSpan(
          text: destination.label,
          style: DefaultTextStyle.of(context).style.copyWith(
            fontSize: 14,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      textWidth = math.max(textWidth, painter.width);
      textHeight = math.max(textHeight, painter.height);
      painter.dispose();
    }
    final minimumWidth = math.max(64.0, textWidth + 20);
    final columns = width >= minimumWidth * 4
        ? 4
        : width >= minimumWidth * 2
        ? 2
        : 1;
    return _TabGeometry(
      columns: columns,
      // Icon (24), gap (4), inner padding (16), outer padding (4),
      // and the outline's layout padding (2) all sit outside the label.
      rowHeight: math.max(kCapsuleBarHeight, (textHeight + 50).ceilToDouble()),
    );
  }
}

class _CapsuleTab extends StatelessWidget {
  const _CapsuleTab({
    required this.destination,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final AppShellDestination destination;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Semantics(
      label: destination.label,
      value: 'Tab ${index + 1} of ${kAppShellDestinations.length}',
      button: true,
      selected: selected,
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashFactory: MediaQuery.disableAnimationsOf(context)
              ? NoSplash.splashFactory
              : null,
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? colors.surfaceSecondary : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? colors.accent : Colors.transparent,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? destination.selected : destination.icon,
                    size: 24,
                    color: selected ? colors.accent : colors.textSecondary,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    destination.label,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? colors.textPrimary
                          : colors.textSecondary,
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
