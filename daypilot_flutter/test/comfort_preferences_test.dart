import 'package:daypilot_flutter/core/providers/bootstrap_providers.dart';
import 'package:daypilot_flutter/core/theme/app_theme.dart';
import 'package:daypilot_flutter/core/theme/comfort_preferences_provider.dart';
import 'package:daypilot_flutter/features/settings/display_comfort_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('comfort choices persist and load without async hydration', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    expect(container.read(comfortPreferencesProvider), const ComfortPreferences());

    final controller = container.read(comfortPreferencesProvider.notifier);
    // Deliberately issue changes before any earlier disk write completes.
    final saves = [
      controller.setCalmLayout(false),
      controller.setReduceMotion(true),
      controller.setTextScaleFactor(1.15),
      controller.setTextScaleFactor(1.3),
    ];
    expect(await Future.wait(saves), everyElement(isTrue));

    final reloaded = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(reloaded.dispose);
    expect(
      reloaded.read(comfortPreferencesProvider),
      const ComfortPreferences(
        calmLayout: false,
        reduceMotion: true,
        textScaleFactor: 1.3,
      ),
    );
  });

  test('invalid stored types and reading sizes fall back safely', () async {
    SharedPreferences.setMockInitialValues({
      kCalmLayoutPrefsKey: 'invalid',
      kReduceMotionPrefsKey: 1,
      kTextScalePrefsKey: 0.5,
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    expect(container.read(comfortPreferencesProvider), const ComfortPreferences());
    expect(
      () => container
          .read(comfortPreferencesProvider.notifier)
          .setTextScaleFactor(0.8),
      throwsArgumentError,
    );
  });

  test('a failed disk write reports failure but leaves the session usable',
      () async {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(_FailingPreferences()),
      ],
    );
    addTearDown(container.dispose);
    final saved = await container
        .read(comfortPreferencesProvider.notifier)
        .setReduceMotion(true);
    expect(saved, isFalse);
    expect(container.read(comfortPreferencesProvider).reduceMotion, isTrue);
  });

  test('larger text composes with nonlinear OS scaling without a cap', () {
    const system = _NonlinearTextScaler();
    const media = MediaQueryData(
      textScaler: system,
      boldText: true,
      highContrast: true,
      accessibleNavigation: true,
    );
    final device = applyComfortPreferences(media, const ComfortPreferences());
    expect(identical(device.textScaler, system), isTrue);

    final larger = applyComfortPreferences(
      media,
      const ComfortPreferences(textScaleFactor: 1.3),
    );
    for (final size in <double>[8, 14, 18, 32, 64]) {
      expect(larger.textScaler.scale(size), closeTo(system.scale(size) * 1.3, 0.001));
      expect(larger.textScaler.scale(size), greaterThan(system.scale(size)));
    }
    expect(larger.boldText, isTrue);
    expect(larger.highContrast, isTrue);
    expect(larger.accessibleNavigation, isTrue);

    final veryLarge = applyComfortPreferences(
      const MediaQueryData(textScaler: TextScaler.linear(3.0)),
      const ComfortPreferences(textScaleFactor: 1.3),
    );
    expect(veryLarge.textScaler.scale(20), 78);
  });

  test('the app preference cannot disable either OS motion preference', () {
    expect(
      applyComfortPreferences(
        const MediaQueryData(disableAnimations: true),
        const ComfortPreferences(reduceMotion: false),
      ).disableAnimations,
      isTrue,
    );
    expect(
      applyComfortPreferences(
        const MediaQueryData(),
        const ComfortPreferences(reduceMotion: false),
        systemReduceMotion: true,
      ).disableAnimations,
      isTrue,
    );
    expect(
      applyComfortPreferences(
        const MediaQueryData(),
        const ComfortPreferences(reduceMotion: true),
      ).disableAnimations,
      isTrue,
    );
    expect(
      applyComfortPreferences(
        const MediaQueryData(),
        const ComfortPreferences(),
      ).disableAnimations,
      isFalse,
    );
  });

  testWidgets('comfort controls remain readable and labeled on a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    try {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            // Avoid a network font fetch; all production colors still apply.
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              extensions: const [DayPilotScheme.dark],
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const DisplayComfortScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final calm = find.byKey(const ValueKey('calm-layout'));
      await tester.scrollUntilVisible(calm, 250);
      await tester.pumpAndSettle();
      expect(tester.getSize(calm).height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(calm),
        isSemantics(
          label: 'Calm layout',
          hasToggledState: true,
          isToggled: true,
          isHeader: false,
        ),
      );
      await tester.tap(calm);
      await tester.pumpAndSettle();
      expect(prefs.getBool(kCalmLayoutPrefsKey), isFalse);
      expect(
        tester.getSemantics(calm),
        isSemantics(
          label: 'Calm layout',
          hasToggledState: true,
          isToggled: false,
          isHeader: false,
        ),
      );

      final largest = find.text('Largest');
      await tester.scrollUntilVisible(largest, 300);
      await tester.pumpAndSettle();
      await tester.tap(largest);
      await tester.pumpAndSettle();
      expect(prefs.getDouble(kTextScalePrefsKey), 1.3);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Largest')),
        isSemantics(
          label: 'Largest',
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          isHeader: false,
        ),
      );

      final motion = find.byKey(const ValueKey('reduce-motion'));
      await tester.scrollUntilVisible(motion, 300);
      await tester.pumpAndSettle();
      await tester.tap(motion);
      await tester.pumpAndSettle();
      expect(prefs.getBool(kReduceMotionPrefsKey), isTrue);
      expect(tester.getSize(motion).height, greaterThanOrEqualTo(48));
      expect(
        tester.getSemantics(motion),
        isSemantics(
          label: 'Reduce motion',
          hasToggledState: true,
          isToggled: true,
          isHeader: false,
        ),
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      // Flutter verifies outstanding handles before package:test tearDown.
      semantics.dispose();
    }
  });
}

class _NonlinearTextScaler extends TextScaler {
  const _NonlinearTextScaler();

  @override
  double scale(double fontSize) => fontSize < 24 ? fontSize * 2.4 : fontSize * 1.8;

  @override
  double get textScaleFactor => 2.4;
}

class _FailingPreferences extends Fake implements SharedPreferences {
  @override
  Object? get(String key) => null;

  @override
  Future<bool> setBool(String key, bool value) async => false;

  @override
  Future<bool> setDouble(String key, double value) async => false;
}
