/// Reusable touch-first, keyboard-optional form controls for MTA-Label Studio.
///
/// Designed for rapid touchscreen and desktop operation:
/// - [LiveTextField]: Instant keystroke propagation without cursor jump.
/// - [TouchNumberStepper] & [TouchIntStepper]: `-` / `+` repeat buttons + optional
///   keyboard entry + optional quick preset pills.
/// - [TouchFontSizeField]: Word-style `A−` / `A+` grow/shrink punto buttons on
///   the right side of the font size input.
/// - [TouchSegmentedTabs] & [TouchBoolTabs]: Touch-friendly segmented tab buttons
///   replacing small switches and dropdowns.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Text input that emits every keystroke live via [onChanged] while preserving
/// cursor position and syncing external changes (Undo/Redo, selection change)
/// when unfocused.
class LiveTextField extends StatefulWidget {
  const LiveTextField({
    super.key,
    required this.fieldKey,
    required this.initialValue,
    required this.decoration,
    required this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
    this.style,
  });

  /// Stable logical identifier (entity + field, NOT the value itself).
  final Key fieldKey;
  final String initialValue;
  final InputDecoration decoration;
  final ValueChanged<String> onChanged;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextStyle? style;

  @override
  State<LiveTextField> createState() => _LiveTextFieldState();
}

class _LiveTextFieldState extends State<LiveTextField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant LiveTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final entityChanged = oldWidget.fieldKey != widget.fieldKey;
    if (entityChanged ||
        (!_focusNode.hasFocus && _controller.text != widget.initialValue)) {
      _controller.value = TextEditingValue(
        text: widget.initialValue,
        selection: TextSelection.collapsed(offset: widget.initialValue.length),
      );
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      style: widget.style,
      decoration: widget.decoration,
      onChanged: widget.onChanged,
    );
  }
}

/// Pure helper computing a clamped (or wrapped) numeric step for testability.
double computeSteppedNumber({
  required double current,
  required double delta,
  double? min,
  double? max,
  bool wrap = false,
  int decimals = 1,
}) {
  var next = current + delta;
  if (wrap && min != null && max != null && max > min) {
    final span = max - min;
    next = ((next - min) % span + span) % span + min;
  } else {
    if (min != null && next < min) next = min;
    if (max != null && next > max) next = max;
  }
  final factor = math.pow(10, decimals);
  return (next * factor).round() / factor;
}

/// Option descriptor for [TouchSegmentedTabs].
class TouchTabOption<T> {
  const TouchTabOption({
    required this.value,
    required this.label,
    this.icon,
    this.bold = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool bold;
}

/// Quick numeric preset chip shown under [TouchNumberStepper] or [TouchIntStepper].
class TouchNumberPreset<T extends num> {
  const TouchNumberPreset(this.value, [String? label]) : _label = label;

  final T value;
  final String? _label;

  String get label => _label ?? value.toString();
}

/// Touch-friendly segmented tab bar replacing tiny switches & short dropdowns.
class TouchSegmentedTabs<T> extends StatelessWidget {
  const TouchSegmentedTabs({
    super.key,
    this.label,
    this.subtitle,
    required this.value,
    required this.options,
    required this.onChanged,
    this.isOverridden = false,
    this.onResetToBase,
    this.height = 38,
  });

  final String? label;
  final String? subtitle;
  final T value;
  final List<TouchTabOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool isOverridden;
  final VoidCallback? onResetToBase;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final borderColor = theme.dividerColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isOverridden ? "$label • Base'den farklı" : label!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isOverridden ? const Color(0xFFF59E0B) : null,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isOverridden && onResetToBase != null)
                  SizedBox(
                    width: 28,
                    height: 24,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      tooltip: "Base'e sıfırla",
                      icon: const Icon(
                        Icons.undo,
                        size: 15,
                        color: Color(0xFFF59E0B),
                      ),
                      onPressed: onResetToBase,
                    ),
                  ),
              ],
            ),
          ),
        Container(
          height: height,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: _buildTabItem(context, options[i]),
                ),
              ],
            ],
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle!,
              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
            ),
          ),
      ],
    );
  }

  Widget _buildTabItem(BuildContext context, TouchTabOption<T> opt) {
    final cs = Theme.of(context).colorScheme;
    final selected = opt.value == value;
    return Material(
      color: selected ? cs.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          if (!selected) onChanged(opt.value);
        },
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: selected
                ? Border.all(color: cs.primary.withValues(alpha: 0.7))
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (opt.icon != null) ...[
                Icon(
                  opt.icon,
                  size: 15,
                  color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  opt.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected || opt.bold
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: selected
                        ? cs.onPrimaryContainer
                        : cs.onSurfaceVariant,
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

/// 2-tab boolean toggle replacing `SwitchListTile` / `CheckboxListTile` for
/// comfortable touchscreen operation.
class TouchBoolTabs extends StatelessWidget {
  const TouchBoolTabs({
    super.key,
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.falseLabel = 'Kapalı',
    this.trueLabel = 'Açık',
    this.falseIcon,
    this.trueIcon,
    this.boldTrueLabel = false,
    this.isOverridden = false,
    this.onResetToBase,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String falseLabel;
  final String trueLabel;
  final IconData? falseIcon;
  final IconData? trueIcon;
  final bool boldTrueLabel;
  final bool isOverridden;
  final VoidCallback? onResetToBase;

  @override
  Widget build(BuildContext context) {
    return TouchSegmentedTabs<bool>(
      label: label,
      subtitle: subtitle,
      value: value,
      isOverridden: isOverridden,
      onResetToBase: onResetToBase,
      options: [
        TouchTabOption(value: false, label: falseLabel, icon: falseIcon),
        TouchTabOption(
          value: true,
          label: trueLabel,
          icon: trueIcon,
          bold: boldTrueLabel,
        ),
      ],
      onChanged: onChanged,
    );
  }
}

/// Touch-friendly numeric input with `−` / `+` hold-to-repeat stepper buttons,
/// optional direct keyboard editing (live), and optional quick preset chips.
class TouchNumberStepper extends StatefulWidget {
  const TouchNumberStepper({
    super.key,
    this.fieldKey,
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 1.0,
    this.min,
    this.max,
    this.wrap = false,
    this.decimals = 1,
    this.unit,
    this.helperText,
    this.isOverridden = false,
    this.onResetToBase,
    this.presets = const [],
    this.compact = false,
  });

  final Key? fieldKey;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final double step;
  final double? min;
  final double? max;
  final bool wrap;
  final int decimals;
  final String? unit;
  final String? helperText;
  final bool isOverridden;
  final VoidCallback? onResetToBase;
  final List<TouchNumberPreset<double>> presets;
  final bool compact;

  @override
  State<TouchNumberStepper> createState() => _TouchNumberStepperState();
}

class _TouchNumberStepperState extends State<TouchNumberStepper> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  String _format(double v) =>
      widget.decimals <= 0 ? v.round().toString() : v.toStringAsFixed(widget.decimals);

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _format(widget.value));
    _focus = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant TouchNumberStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    final keyChanged = oldWidget.fieldKey != widget.fieldKey;
    final valChanged = (oldWidget.value - widget.value).abs() > 1e-9;
    if (keyChanged || (valChanged && !_focus.hasFocus)) {
      _ctrl.text = _format(widget.value);
    }
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) {
      _ctrl.text = _format(widget.value);
    }
  }

  void _stepBy(double delta) {
    final next = computeSteppedNumber(
      current: widget.value,
      delta: delta,
      min: widget.min,
      max: widget.max,
      wrap: widget.wrap,
      decimals: widget.decimals,
    );
    if ((next - widget.value).abs() > 1e-9) {
      _ctrl.text = _format(next);
      widget.onChanged(next);
    }
  }

  void _handleTyped(String raw) {
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (parsed == null) return;
    final clamped = computeSteppedNumber(
      current: parsed,
      delta: 0,
      min: widget.min,
      max: widget.max,
      wrap: widget.wrap,
      decimals: widget.decimals,
    );
    if ((clamped - widget.value).abs() > 1e-9) {
      widget.onChanged(clamped);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final btnSize = widget.compact ? 32.0 : 38.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.isOverridden
                      ? "${widget.label} • Base'den farklı"
                      : widget.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: widget.compact ? 11 : 12,
                    color: widget.isOverridden ? const Color(0xFFF59E0B) : null,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.isOverridden && widget.onResetToBase != null)
                SizedBox(
                  width: 26,
                  height: 22,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: "Base'e sıfırla",
                    icon: const Icon(
                      Icons.undo,
                      size: 15,
                      color: Color(0xFFF59E0B),
                    ),
                    onPressed: widget.onResetToBase,
                  ),
                ),
            ],
          ),
        ),
        Container(
          height: btnSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _focus.hasFocus ? cs.primary : theme.dividerColor,
            ),
            color: cs.surfaceContainerHighest.withValues(alpha: 0.25),
          ),
          child: Row(
            children: [
              _RepeatTouchButton(
                width: btnSize,
                height: btnSize,
                tooltip: 'Azalt',
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(7),
                ),
                onStep: () => _stepBy(-widget.step),
                child: Icon(Icons.remove, size: widget.compact ? 16 : 18),
              ),
              VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  style: TextStyle(
                    fontSize: widget.compact ? 12 : 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    suffixText: widget.unit,
                    suffixStyle: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  onChanged: _handleTyped,
                  onSubmitted: _handleTyped,
                ),
              ),
              VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),
              _RepeatTouchButton(
                width: btnSize,
                height: btnSize,
                tooltip: 'Artır',
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(7),
                ),
                onStep: () => _stepBy(widget.step),
                child: Icon(Icons.add, size: widget.compact ? 16 : 18),
              ),
            ],
          ),
        ),
        if (widget.presets.isNotEmpty) ...[
          const SizedBox(height: 6),
          TouchSegmentedTabs<double>(
            value: widget.value,
            height: 32,
            options: [
              for (final p in widget.presets)
                TouchTabOption(value: p.value, label: p.label),
            ],
            onChanged: (v) {
              _ctrl.text = _format(v);
              widget.onChanged(v);
            },
          ),
        ],
        if (widget.helperText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              widget.helperText!,
              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
            ),
          ),
      ],
    );
  }
}

/// Integer convenience wrapper around [TouchNumberStepper].
class TouchIntStepper extends StatelessWidget {
  const TouchIntStepper({
    super.key,
    this.fieldKey,
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min,
    this.max,
    this.unit,
    this.helperText,
    this.isOverridden = false,
    this.onResetToBase,
    this.presets = const [],
    this.compact = false,
  });

  final Key? fieldKey;
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int step;
  final int? min;
  final int? max;
  final String? unit;
  final String? helperText;
  final bool isOverridden;
  final VoidCallback? onResetToBase;
  final List<TouchNumberPreset<int>> presets;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TouchNumberStepper(
      fieldKey: fieldKey,
      label: label,
      value: value.toDouble(),
      step: step.toDouble(),
      min: min?.toDouble(),
      max: max?.toDouble(),
      decimals: 0,
      unit: unit,
      helperText: helperText,
      isOverridden: isOverridden,
      onResetToBase: onResetToBase,
      compact: compact,
      presets: [
        for (final p in presets) TouchNumberPreset(p.value.toDouble(), p.label),
      ],
      onChanged: (v) => onChanged(v.round()),
    );
  }
}

/// Word-style Font Size (pt) input with `A−` and `A+` grow/shrink buttons
/// attached on the right side for one-tap sizing without a keyboard.
class TouchFontSizeField extends StatefulWidget {
  const TouchFontSizeField({
    super.key,
    this.fieldKey,
    required this.label,
    required this.valuePt,
    required this.onChanged,
    this.minPt = 4.0,
    this.maxPt = 96.0,
    this.isOverridden = false,
    this.onResetToBase,
  });

  final Key? fieldKey;
  final String label;
  final double valuePt;
  final ValueChanged<double> onChanged;
  final double minPt;
  final double maxPt;
  final bool isOverridden;
  final VoidCallback? onResetToBase;

  @override
  State<TouchFontSizeField> createState() => _TouchFontSizeFieldState();
}

class _TouchFontSizeFieldState extends State<TouchFontSizeField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  String _format(double v) => v.toStringAsFixed(1);

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _format(widget.valuePt));
    _focus = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant TouchFontSizeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final keyChanged = oldWidget.fieldKey != widget.fieldKey;
    final valChanged = (oldWidget.valuePt - widget.valuePt).abs() > 1e-9;
    if (keyChanged || (valChanged && !_focus.hasFocus)) {
      _ctrl.text = _format(widget.valuePt);
    }
  }

  void _onFocusChange() {
    if (!_focus.hasFocus) {
      _ctrl.text = _format(widget.valuePt);
    }
  }

  void _bump(int direction) {
    final step = widget.valuePt < 8.0 && direction < 0
        ? 0.5
        : (widget.valuePt < 8.0 && direction > 0 ? 0.5 : 1.0);
    final next = computeSteppedNumber(
      current: widget.valuePt,
      delta: step * direction,
      min: widget.minPt,
      max: widget.maxPt,
      decimals: 1,
    );
    if ((next - widget.valuePt).abs() > 1e-9) {
      _ctrl.text = _format(next);
      widget.onChanged(next);
    }
  }

  void _handleTyped(String raw) {
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (parsed == null) return;
    if (parsed < widget.minPt || parsed > widget.maxPt) return;
    if ((parsed - widget.valuePt).abs() > 1e-9) {
      widget.onChanged(parsed);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.isOverridden
                      ? "${widget.label} • Base'den farklı"
                      : widget.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: widget.isOverridden ? const Color(0xFFF59E0B) : null,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.isOverridden && widget.onResetToBase != null)
                SizedBox(
                  width: 26,
                  height: 22,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: "Base'e sıfırla",
                    icon: const Icon(
                      Icons.undo,
                      size: 15,
                      color: Color(0xFFF59E0B),
                    ),
                    onPressed: widget.onResetToBase,
                  ),
                ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 40,
                child: TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    suffixText: 'pt',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.horizontal(
                        left: Radius.circular(8),
                      ),
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                  onChanged: _handleTyped,
                  onSubmitted: _handleTyped,
                ),
              ),
            ),
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(8),
                ),
                border: Border(
                  top: BorderSide(color: theme.dividerColor),
                  right: BorderSide(color: theme.dividerColor),
                  bottom: BorderSide(color: theme.dividerColor),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RepeatTouchButton(
                    width: 42,
                    height: 38,
                    tooltip: 'Punto Küçült (A−)',
                    borderRadius: BorderRadius.zero,
                    onStep: () => _bump(-1),
                    child: const Text(
                      'A−',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: theme.dividerColor,
                  ),
                  _RepeatTouchButton(
                    width: 42,
                    height: 38,
                    tooltip: 'Punto Büyüt (A+)',
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(7),
                    ),
                    onStep: () => _bump(1),
                    child: const Text(
                      'A+',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Touch button that fires once on tap and repeats smoothly while held down.
class _RepeatTouchButton extends StatefulWidget {
  const _RepeatTouchButton({
    required this.width,
    required this.height,
    required this.tooltip,
    required this.borderRadius,
    required this.onStep,
    required this.child,
  });

  final double width;
  final double height;
  final String tooltip;
  final BorderRadius borderRadius;
  final VoidCallback onStep;
  final Widget child;

  @override
  State<_RepeatTouchButton> createState() => _RepeatTouchButtonState();
}

class _RepeatTouchButtonState extends State<_RepeatTouchButton> {
  Timer? _initialDelay;
  Timer? _repeatTimer;

  void _startHold() {
    _stopHold();
    _initialDelay = Timer(const Duration(milliseconds: 350), () {
      _repeatTimer = Timer.periodic(
        const Duration(milliseconds: 85),
        (_) => widget.onStep(),
      );
    });
  }

  void _stopHold() {
    _initialDelay?.cancel();
    _initialDelay = null;
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  @override
  void dispose() {
    _stopHold();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onLongPressStart: (_) => _startHold(),
        onLongPressEnd: (_) => _stopHold(),
        onLongPressCancel: _stopHold,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          child: InkWell(
            borderRadius: widget.borderRadius,
            onTap: widget.onStep,
            child: SizedBox(
              width: widget.width,
              height: widget.height,
              child: Center(child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
