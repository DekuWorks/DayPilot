import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/bootstrap_providers.dart';

const kCalmLayoutPrefsKey = 'display_calm_layout';
const kReduceMotionPrefsKey = 'display_reduce_motion';
const kTextScalePrefsKey = 'display_text_scale';
const comfortTextScales = <double>[1.0, 1.15, 1.3];

/// Local presentation choices. These do not change account or calendar data.
@immutable
class ComfortPreferences {
  const ComfortPreferences({
    this.calmLayout = true,
    this.reduceMotion = false,
    this.textScaleFactor = 1.0,
  });

  final bool calmLayout;
  final bool reduceMotion;

  /// An additional reading-size multiplier, applied after the OS text scaler.
  /// It never replaces, reduces, or caps the device's accessibility text size.
  final double textScaleFactor;

  ComfortPreferences copyWith({
    bool? calmLayout,
    bool? reduceMotion,
    double? textScaleFactor,
  }) =>
      ComfortPreferences(
        calmLayout: calmLayout ?? this.calmLayout,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        textScaleFactor: textScaleFactor ?? this.textScaleFactor,
      );

  @override
  bool operator ==(Object other) =>
      other is ComfortPreferences &&
      other.calmLayout == calmLayout &&
      other.reduceMotion == reduceMotion &&
      other.textScaleFactor == textScaleFactor;

  @override
  int get hashCode => Object.hash(calmLayout, reduceMotion, textScaleFactor);
}

class ComfortPreferencesController extends Notifier<ComfortPreferences> {
  Future<bool> _pendingWrite = Future<bool>.value(true);

  @override
  ComfortPreferences build() {
    // Bootstrap initializes SharedPreferences before the app is mounted,
    // matching ThemeModeController. No async hydration can overwrite a tap.
    final prefs = ref.watch(sharedPreferencesProvider);
    final calm = prefs.get(kCalmLayoutPrefsKey);
    final motion = prefs.get(kReduceMotionPrefsKey);
    final scale = prefs.get(kTextScalePrefsKey);
    return ComfortPreferences(
      calmLayout: calm is bool ? calm : true,
      reduceMotion: motion is bool ? motion : false,
      textScaleFactor:
          scale is double && comfortTextScales.contains(scale) ? scale : 1.0,
    );
  }

  Future<bool> setCalmLayout(bool value) {
    state = state.copyWith(calmLayout: value);
    return _persist();
  }

  Future<bool> setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
    return _persist();
  }

  Future<bool> setTextScaleFactor(double value) {
    if (!comfortTextScales.contains(value)) {
      throw ArgumentError.value(value, 'value', 'Unsupported reading size');
    }
    state = state.copyWith(textScaleFactor: value);
    return _persist();
  }

  /// Retries every current value, including any earlier failed write.
  Future<bool> save() => _persist();

  Future<bool> _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    final snapshot = state;
    // Serialize snapshots so rapid changes cannot persist an older selection
    // last. A failed disk write leaves the current session usable and is
    // reported to the screen instead of becoming an unhandled async error.
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        final results = await Future.wait<bool>([
          prefs.setBool(kCalmLayoutPrefsKey, snapshot.calmLayout),
          prefs.setBool(kReduceMotionPrefsKey, snapshot.reduceMotion),
          prefs.setDouble(kTextScalePrefsKey, snapshot.textScaleFactor),
        ]);
        return results.every((saved) => saved);
      } catch (_) {
        return false;
      }
    });
    return _pendingWrite;
  }
}

final comfortPreferencesProvider =
    NotifierProvider<ComfortPreferencesController, ComfortPreferences>(
  ComfortPreferencesController.new,
);

/// Combines preferences with the original media data, preserving every other
/// accessibility flag. [systemReduceMotion] includes iOS Reduce Motion, which
/// is separate from the platform's disableAnimations flag.
MediaQueryData applyComfortPreferences(
  MediaQueryData media,
  ComfortPreferences preferences, {
  bool systemReduceMotion = false,
}) {
  final scale = preferences.textScaleFactor;
  return media.copyWith(
    disableAnimations: media.disableAnimations ||
        systemReduceMotion ||
        preferences.reduceMotion,
    textScaler: scale > 1
        ? ComfortTextScaler(media.textScaler, scale)
        : media.textScaler,
  );
}

/// Composes with nonlinear OS scaling instead of flattening it to a number.
@immutable
class ComfortTextScaler extends TextScaler {
  const ComfortTextScaler(this.systemScaler, this.additionalScale)
      : assert(additionalScale >= 1);

  final TextScaler systemScaler;
  final double additionalScale;

  @override
  double scale(double fontSize) => systemScaler.scale(fontSize) * additionalScale;

  // TextScaler still requires this compatibility estimate. Layout uses scale.
  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is ComfortTextScaler &&
      other.systemScaler == systemScaler &&
      other.additionalScale == additionalScale;

  @override
  int get hashCode => Object.hash(systemScaler, additionalScale);
}
