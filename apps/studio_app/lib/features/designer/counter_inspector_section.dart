/// Inspector widgets for `promptAtPrint` switch and `{{counter:...}}` defaults
/// (startValue, step, padWidth, prefix, suffix).
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'designer_controller.dart';

/// Displays the `Yazdırma Ekranında İste` switch (ONLY for elements containing
/// `{{variable}}` or `{{counter:...}}` placeholders) and counter default editors
/// for any `{{counter:...}}` tokens referenced by [element].
class ElementPromptAndCountersSection extends StatelessWidget {
  const ElementPromptAndCountersSection({
    super.key,
    required this.element,
    required this.state,
    required this.ctrl,
  });

  final LabelElement element;
  final DesignerState state;
  final DesignerController ctrl;

  static const _varEngine = VariableEngine();

  @override
  Widget build(BuildContext context) {
    final fieldKeys = _varEngine.extractFieldKeys([element]).toList()..sort();
    final counterKeys = _varEngine.extractCounterKeys([element]).toList()
      ..sort();
    final hasPromptable = fieldKeys.isNotEmpty || counterKeys.isNotEmpty;

    if (!hasPromptable && counterKeys.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 22),
        if (hasPromptable) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Yazdırma Ekranında İste'),
            subtitle: const Text(
              'Yazdırırken bu ögedeki değişken / sayaç değerini sorar',
              style: TextStyle(fontSize: 11),
            ),
            value: element.promptAtPrint,
            onChanged: (v) => ctrl.updateElementProperties(
              element.id,
              {ElementPropertyKeys.promptAtPrint: v},
              description: v
                  ? 'Yazdırma ekranında istemeyi aç'
                  : 'Yazdırma ekranında istemeyi kapat',
            ),
          ),
        ],
        if (counterKeys.isNotEmpty) ...[
          const Divider(height: 22),
          Row(
            children: [
              const Icon(Icons.pin_outlined, size: 15, color: Color(0xFF38BDF8)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sayaç Ayarları',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final key in counterKeys)
            CounterConfigEditorCard(
              counterKey: key,
              config:
                  state.baseTemplate.counterDefaults[key] ??
                  const CounterConfig(),
              onChanged: (cfg) => ctrl.updateCounterConfig(key, cfg),
            ),
        ],
      ],
    );
  }
}

/// Lists all counters referenced anywhere in the active Base template inside
/// the Base Media Inspector.
class AllTemplateCountersSection extends StatelessWidget {
  const AllTemplateCountersSection({
    super.key,
    required this.state,
    required this.ctrl,
  });

  final DesignerState state;
  final DesignerController ctrl;

  static const _varEngine = VariableEngine();

  @override
  Widget build(BuildContext context) {
    final discovered = _varEngine.extractCounterKeys(
      state.baseTemplate.elements.values,
    );
    final allKeys = <String>{
      ...discovered,
      ...state.baseTemplate.counterDefaults.keys,
    }.toList()
      ..sort();

    if (allKeys.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 28),
        Row(
          children: [
            const Icon(Icons.pin_outlined, size: 16, color: Color(0xFF38BDF8)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Şablon Sayaçları (${allKeys.length})',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Varsayılan başlangıç değeri, artış adımı ve hane sayısı ayarları. '
          'Yazdırma ekranında ayrıca anlık değiştirilebilir.',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 10),
        for (final key in allKeys)
          CounterConfigEditorCard(
            counterKey: key,
            config:
                state.baseTemplate.counterDefaults[key] ??
                const CounterConfig(),
            onChanged: (cfg) => ctrl.updateCounterConfig(key, cfg),
          ),
      ],
    );
  }
}

/// Reusable editor card for a single [CounterConfig] (`startValue`, `step`,
/// `padWidth`, `prefix`, `suffix`).
class CounterConfigEditorCard extends StatelessWidget {
  const CounterConfigEditorCard({
    super.key,
    required this.counterKey,
    required this.config,
    required this.onChanged,
  });

  final String counterKey;
  final CounterConfig config;
  final ValueChanged<CounterConfig> onChanged;

  @override
  Widget build(BuildContext context) {
    final p1 = config.formatValue(config.startValue);
    final p2 = config.formatValue(config.startValue + config.step);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '{{counter:$counterKey}}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '$p1, $p2…',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF38BDF8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _CounterNumberField(
                  fieldKey: ValueKey('cnt_start_${counterKey}_${config.startValue}'),
                  label: 'Başlangıç',
                  value: config.startValue,
                  onCommit: (v) => onChanged(config.copyWith(startValue: v)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CounterNumberField(
                  fieldKey: ValueKey('cnt_step_${counterKey}_${config.step}'),
                  label: 'Artış',
                  value: config.step,
                  minValue: 1,
                  onCommit: (v) => onChanged(config.copyWith(step: v)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CounterNumberField(
                  fieldKey: ValueKey('cnt_pad_${counterKey}_${config.padWidth}'),
                  label: 'Hane',
                  value: config.padWidth,
                  minValue: 0,
                  maxValue: 16,
                  onCommit: (v) => onChanged(config.copyWith(padWidth: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _CounterTextField(
                  fieldKey: ValueKey('cnt_pre_${counterKey}_${config.prefix}'),
                  label: 'Ön Ek',
                  value: config.prefix,
                  onCommit: (v) => onChanged(config.copyWith(prefix: v)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CounterTextField(
                  fieldKey: ValueKey('cnt_suf_${counterKey}_${config.suffix}'),
                  label: 'Son Ek',
                  value: config.suffix,
                  onCommit: (v) => onChanged(config.copyWith(suffix: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CounterNumberField extends StatefulWidget {
  const _CounterNumberField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.onCommit,
    this.minValue,
    this.maxValue,
  });

  final Key fieldKey;
  final String label;
  final int value;
  final ValueChanged<int> onCommit;
  final int? minValue;
  final int? maxValue;

  @override
  State<_CounterNumberField> createState() => _CounterNumberFieldState();
}

class _CounterNumberFieldState extends State<_CounterNumberField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value.toString());
    _focus = FocusNode()..addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant _CounterNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fieldKey != widget.fieldKey && !_focus.hasFocus) {
      _ctrl.text = widget.value.toString();
    }
  }

  void _onFocus() {
    if (!_focus.hasFocus) _commit(_ctrl.text);
  }

  void _commit(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) {
      _ctrl.text = widget.value.toString();
      return;
    }
    var clamped = parsed;
    if (widget.minValue != null && clamped < widget.minValue!) {
      clamped = widget.minValue!;
    }
    if (widget.maxValue != null && clamped > widget.maxValue!) {
      clamped = widget.maxValue!;
    }
    if (clamped != widget.value) {
      widget.onCommit(clamped);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      focusNode: _focus,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onSubmitted: _commit,
    );
  }
}

class _CounterTextField extends StatefulWidget {
  const _CounterTextField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.onCommit,
  });

  final Key fieldKey;
  final String label;
  final String value;
  final ValueChanged<String> onCommit;

  @override
  State<_CounterTextField> createState() => _CounterTextFieldState();
}

class _CounterTextFieldState extends State<_CounterTextField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
    _focus = FocusNode()..addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant _CounterTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fieldKey != widget.fieldKey && !_focus.hasFocus) {
      _ctrl.text = widget.value;
    }
  }

  void _onFocus() {
    if (!_focus.hasFocus && _ctrl.text != widget.value) {
      widget.onCommit(_ctrl.text);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      focusNode: _focus,
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onSubmitted: widget.onCommit,
    );
  }
}
