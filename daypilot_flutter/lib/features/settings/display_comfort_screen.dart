import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/comfort_preferences_provider.dart';
import '../../core/theme/theme_mode_provider.dart';

/// Presentation preferences are available without diagnosis or onboarding.
class DisplayComfortScreen extends ConsumerStatefulWidget {
  const DisplayComfortScreen({super.key});

  @override
  ConsumerState<DisplayComfortScreen> createState() =>
      _DisplayComfortScreenState();
}

class _DisplayComfortScreenState extends ConsumerState<DisplayComfortScreen> {
  bool _saveFailed = false;
  int _saveRequest = 0;

  Future<void> _save(Future<bool> operation) async {
    final request = ++_saveRequest;
    bool saved;
    try {
      saved = await operation;
    } catch (_) {
      saved = false;
    }
    if (!mounted || request != _saveRequest) return;
    setState(() => _saveFailed = !saved);
  }

  Future<bool> _saveTheme(ThemeMode mode) =>
      ref.read(themeModeProvider.notifier).setModeWithResult(mode);

  Future<bool> _retry() async {
    final mode = ref.read(themeModeProvider);
    final comfortSaved =
        await ref.read(comfortPreferencesProvider.notifier).save();
    final themeSaved = await _saveTheme(mode);
    return comfortSaved && themeSaved;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    final preferences = ref.watch(comfortPreferencesProvider);
    final controller = ref.read(comfortPreferencesProvider.notifier);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      backgroundColor: colors.backgroundPrimary,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: colors.textPrimary,
                    ),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/settings');
                      }
                    },
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Back'),
                  ),
                ),
                const SizedBox(height: 16),
                // A scrolling heading can grow with text size without a fixed
                // app-bar height clipping it on smaller phones.
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    'Display & comfort',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose how DayPilot looks and feels. '
                  'Changes apply as you choose them.',
                  style: TextStyle(color: colors.textSecondary, height: 1.5),
                ),
                if (_saveFailed) ...[
                  const SizedBox(height: 20),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Your changes apply now, but could not be saved on '
                      'this device. Try again.',
                      style: TextStyle(color: colors.textPrimary),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton(
                      onPressed: () => _save(_retry()),
                      child: const Text('Retry saving'),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                _PreferenceSection(
                  title: 'Layout',
                  child: _ComfortSwitchTile(
                    key: const ValueKey('calm-layout'),
                    title: 'Calm layout',
                    description: 'Start Today with your agenda. '
                        'Keep summaries and extra tools tucked away until needed.',
                    value: preferences.calmLayout,
                    onChanged: (value) => _save(controller.setCalmLayout(value)),
                  ),
                ),
                _PreferenceSection(
                  title: 'Reading size',
                  description: 'Your device text size is always respected. '
                      'You can make DayPilot text a little larger here.',
                  child: RadioGroup<double>(
                    groupValue: preferences.textScaleFactor,
                    onChanged: (value) {
                      if (value != null) {
                        _save(controller.setTextScaleFactor(value));
                      }
                    },
                    child: const Column(
                      children: [
                        _ComfortRadioTile<double>(
                          value: 1.0,
                          title: 'Device size',
                          description: 'Use your device reading size.',
                        ),
                        SizedBox(height: 8),
                        _ComfortRadioTile<double>(
                          value: 1.15,
                          title: 'Larger',
                          description: 'Add 15% to your device reading size.',
                        ),
                        SizedBox(height: 8),
                        _ComfortRadioTile<double>(
                          value: 1.3,
                          title: 'Largest',
                          description: 'Add 30% to your device reading size.',
                        ),
                      ],
                    ),
                  ),
                ),
                _PreferenceSection(
                  title: 'Appearance',
                  child: RadioGroup<ThemeMode>(
                    groupValue: themeMode,
                    onChanged: (value) {
                      if (value != null) _save(_saveTheme(value));
                    },
                    child: const Column(
                      children: [
                        _ComfortRadioTile<ThemeMode>(
                          value: ThemeMode.system,
                          title: 'Match device',
                          description: 'Follow your device light or dark setting.',
                        ),
                        SizedBox(height: 8),
                        _ComfortRadioTile<ThemeMode>(
                          value: ThemeMode.light,
                          title: 'Light',
                          description: 'Soft light surfaces with forest green.',
                        ),
                        SizedBox(height: 8),
                        _ComfortRadioTile<ThemeMode>(
                          value: ThemeMode.dark,
                          title: 'Dark',
                          description: 'Deep green surfaces with light text.',
                        ),
                      ],
                    ),
                  ),
                ),
                _PreferenceSection(
                  title: 'Motion',
                  child: _ComfortSwitchTile(
                    key: const ValueKey('reduce-motion'),
                    title: 'Reduce motion',
                    description: 'Turn on for instant page changes. If your '
                        'device already reduces motion, DayPilot follows it '
                        'even when this switch is off.',
                    value: preferences.reduceMotion,
                    onChanged: (value) => _save(controller.setReduceMotion(value)),
                  ),
                ),
                Text(
                  'Layout, reading size, and motion preferences are saved '
                  'on this device.',
                  style: TextStyle(color: colors.textSecondary, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceSection extends StatelessWidget {
  const _PreferenceSection({
    required this.title,
    required this.child,
    this.description,
  });

  final String title;
  final String? description;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                style: TextStyle(color: context.dp.textSecondary, height: 1.5),
              ),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}

/// Native radio-group behavior with static visuals. Keyboard arrow navigation,
/// checked semantics, and focus remain intact without animating selection.
class _ComfortRadioTile<T> extends StatefulWidget {
  const _ComfortRadioTile({
    required this.value,
    required this.title,
    required this.description,
  });

  final T value;
  final String title;
  final String description;

  @override
  State<_ComfortRadioTile<T>> createState() => _ComfortRadioTileState<T>();
}

class _ComfortRadioTileState<T> extends State<_ComfortRadioTile<T>> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Semantics(
      container: true,
      child: RawRadio<T>(
        value: widget.value,
        enabled: true,
        toggleable: false,
        autofocus: false,
        focusNode: _focusNode,
        groupRegistry: RadioGroup.maybeOf<T>(context),
        mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
        builder: (context, state) {
          final selected = state.value == true;
          final focused = state.states.contains(WidgetState.focused);
          return Semantics(
            label: widget.title,
            hint: widget.description,
            child: ExcludeSemantics(
              child: _PreferenceTileBody(
                title: widget.title,
                description: widget.description,
                focused: focused,
                selected: selected,
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? colors.accent : colors.textSecondary,
                  size: 24,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A labeled switch without a moving thumb, bounce, or autoplay effect.
class _ComfortSwitchTile extends StatefulWidget {
  const _ComfortSwitchTile({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<_ComfortSwitchTile> createState() => _ComfortSwitchTileState();
}

class _ComfortSwitchTileState extends State<_ComfortSwitchTile> {
  bool _focused = false;
  bool _showFocus = false;

  void _toggle() => widget.onChanged(!widget.value);

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Semantics(
      container: true,
      label: widget.title,
      hint: widget.description,
      enabled: true,
      toggled: widget.value,
      focusable: true,
      focused: _focused,
      onTap: _toggle,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onShowFocusHighlight: (focused) => setState(() => _showFocus = focused),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _toggle,
          child: ExcludeSemantics(
            child: _PreferenceTileBody(
              title: widget.title,
              description: widget.description,
              focused: _showFocus,
              selected: widget.value,
              trailing: Container(
                width: 48,
                height: 28,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: widget.value ? colors.accent : colors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.value ? colors.accent : colors.textSecondary,
                  ),
                ),
                child: Align(
                  alignment: widget.value
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.textPrimary,
                    ),
                    child: Icon(
                      widget.value ? Icons.check_rounded : Icons.remove_rounded,
                      size: 15,
                      color: colors.backgroundPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceTileBody extends StatelessWidget {
  const _PreferenceTileBody({
    required this.title,
    required this.description,
    required this.focused,
    required this.selected,
    this.leading,
    this.trailing,
  });

  final String title;
  final String description;
  final bool focused;
  final bool selected;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.dp;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? colors.surfaceSecondary : colors.surfacePrimary,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: focused
              ? colors.textPrimary
              : selected
                  ? colors.accent
                  : colors.borderSubtle,
          width: 2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null) ...[
            Padding(padding: const EdgeInsets.only(top: 2), child: leading),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(color: colors.textSecondary, height: 1.5),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            Padding(padding: const EdgeInsets.only(top: 2), child: trailing),
          ],
        ],
      ),
    );
  }
}
