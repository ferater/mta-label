/// Shared print-time prompt panel for variables marked `promptAtPrint` and
/// counter start-value overrides with `persistCounterOverrides` toggle.
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../products/products_screen.dart';

/// Snapshot of resolved counter state for a given template/variant/scope.
class ResolvedCounterStatus {
  const ResolvedCounterStatus({
    required this.key,
    required this.config,
    required this.nextValue,
    required this.isPrompted,
    this.lastPrintedValue,
  });

  final String key;
  final CounterConfig config;
  final int nextValue;
  final int? lastPrintedValue;
  final bool isPrompted;
}

/// Computes the expected next value & effective formatting for counter [key].
ResolvedCounterStatus resolveCounterStatus({
  required String key,
  required CounterScope scope,
  required BaseTemplate base,
  required ProductVariant? variant,
  required List<SerialCounter> serverCounters,
  required bool isPrompted,
}) {
  final scopeRef = switch (scope) {
    CounterScope.global => null,
    CounterScope.base => base.id,
    CounterScope.variant => variant?.id ?? base.id,
  };
  final existing = serverCounters
      .where(
        (c) => c.key == key && c.scope == scope && c.scopeRefId == scopeRef,
      )
      .firstOrNull;
  final baseCfg = base.counterDefaults[key];
  final fallback = baseCfg ?? const CounterConfig();
  final effectiveCfg = CounterConfig(
    startValue: fallback.startValue,
    step: baseCfg?.step ?? existing?.step ?? fallback.step,
    padWidth: baseCfg?.padWidth ?? existing?.padWidth ?? fallback.padWidth,
    prefix: baseCfg?.prefix ?? existing?.prefix ?? fallback.prefix,
    suffix: baseCfg?.suffix ?? existing?.suffix ?? fallback.suffix,
  );
  final nextValue = existing != null
      ? existing.currentValue + effectiveCfg.step
      : effectiveCfg.startValue;
  return ResolvedCounterStatus(
    key: key,
    config: effectiveCfg,
    nextValue: nextValue,
    lastPrintedValue: existing?.currentValue,
    isPrompted: isPrompted,
  );
}

/// Reusable UI section collecting print-time variable values (for elements with
/// `promptAtPrint == true`) and counter start-value overrides + persistence flag.
class PrintPromptPanel extends StatelessWidget {
  const PrintPromptPanel({
    super.key,
    required this.effective,
    required this.counterScope,
    required this.serverCounters,
    required this.copies,
    required this.fieldOverrides,
    required this.counterStartOverrides,
    required this.persistCounterOverrides,
    required this.onFieldChanged,
    required this.onCounterStartChanged,
    required this.onPersistChanged,
    this.compact = false,
  });

  final EffectiveTemplate effective;
  final CounterScope counterScope;
  final List<SerialCounter> serverCounters;
  final int copies;
  final Map<String, String> fieldOverrides;
  final Map<String, int> counterStartOverrides;
  final bool persistCounterOverrides;
  final void Function(String key, String value) onFieldChanged;
  final void Function(String key, int? startValue) onCounterStartChanged;
  final ValueChanged<bool> onPersistChanged;
  final bool compact;

  static const _varEngine = VariableEngine();

  @override
  Widget build(BuildContext context) {
    final promptFields = _varEngine.extractPromptFieldKeys(effective.elements)
      ..toList();
    final sortedFields = promptFields.toList()..sort();

    final allCounterKeys = _varEngine
        .extractCounterKeys(effective.elements, printableOnly: true)
        .toList()
      ..sort();
    final promptCounterKeys = _varEngine.extractPromptCounterKeys(
      effective.elements,
    );

    if (sortedFields.isEmpty && allCounterKeys.isEmpty) {
      return const SizedBox.shrink();
    }

    final base = effective.baseTemplate;
    final variant = effective.variant;
    final safeCopies = copies < 1 ? 1 : copies;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (sortedFields.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.edit_note, size: 17, color: Color(0xFF38BDF8)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Yazdırma Öncesi Değişkenler',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final key in sortedFields) ...[
            _PromptTextInput(
              fieldKey: ValueKey(
                'pf_${base.id}_${variant?.id ?? 'base'}_$key',
              ),
              label: variableDisplayLabel(key),
              initialValue:
                  fieldOverrides[key] ??
                  variant?.fieldValues[key] ??
                  base.defaultFieldValues[key] ??
                  '',
              onChanged: (v) => onFieldChanged(key, v),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (allCounterKeys.isNotEmpty) ...[
          if (sortedFields.isNotEmpty) const Divider(height: 18),
          Row(
            children: [
              const Icon(Icons.pin_outlined, size: 17, color: Color(0xFF10B981)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sayaç Başlangıç Değerleri',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Başarısız baskı sonrası veya özel serileme için başlangıç numarasını '
            'değiştirebilirsiniz.',
            style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 8),
          for (final key in allCounterKeys) ...[
            _buildCounterRow(
              context,
              resolveCounterStatus(
                key: key,
                scope: counterScope,
                base: base,
                variant: variant,
                serverCounters: serverCounters,
                isPrompted: promptCounterKeys.contains(key),
              ),
              safeCopies,
            ),
            const SizedBox(height: 8),
          ],
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: compact,
            controlAffinity: ListTileControlAffinity.leading,
            value: persistCounterOverrides,
            onChanged: (v) {
              if (v != null) onPersistChanged(v);
            },
            title: const Text(
              'Sayacı bu değerden devam ettir',
              style: TextStyle(fontSize: 13),
            ),
            subtitle: const Text(
              'Açıkken başarılı baskı sonrası sayaç güncellenir. '
              'Yazdırma başarısız olursa sayaç otomatik korunur.',
              style: TextStyle(fontSize: 11),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCounterRow(
    BuildContext context,
    ResolvedCounterStatus status,
    int safeCopies,
  ) {
    final effectiveStart =
        counterStartOverrides[status.key] ?? status.nextValue;
    final lastNum = effectiveStart + (safeCopies - 1) * status.config.step;
    final rangePreview = safeCopies == 1
        ? status.config.formatValue(effectiveStart)
        : '${status.config.formatValue(effectiveStart)} .. '
              '${status.config.formatValue(lastNum)}';
    final statusHint = status.lastPrintedValue != null
        ? 'Son basılan: ${status.config.formatValue(status.lastPrintedValue!)} • Sıradaki: ${status.config.formatValue(status.nextValue)}'
        : 'Henüz basılmadı • Varsayılan: ${status.config.formatValue(status.nextValue)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PromptCounterInput(
          fieldKey: ValueKey(
            'pc_${effective.baseTemplate.id}_${effective.variant?.id ?? 'base'}_${counterScope.name}_${status.key}_${status.nextValue}',
          ),
          label: status.isPrompted
              ? 'Sayaç: ${status.key} (Başlangıç — İstenen)'
              : 'Sayaç: ${status.key} (Başlangıç Değeri)',
          initialValue: effectiveStart,
          defaultNextValue: status.nextValue,
          helperText: '$statusHint  |  Basılacak: $rangePreview',
          onChanged: (val) => onCounterStartChanged(status.key, val),
        ),
      ],
    );
  }
}

class _PromptTextInput extends StatefulWidget {
  const _PromptTextInput({
    required this.fieldKey,
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final Key fieldKey;
  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  State<_PromptTextInput> createState() => _PromptTextInputState();
}

class _PromptTextInputState extends State<_PromptTextInput> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant _PromptTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fieldKey != widget.fieldKey) {
      _ctrl.text = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: widget.onChanged,
    );
  }
}

class _PromptCounterInput extends StatefulWidget {
  const _PromptCounterInput({
    required this.fieldKey,
    required this.label,
    required this.initialValue,
    required this.defaultNextValue,
    required this.helperText,
    required this.onChanged,
  });

  final Key fieldKey;
  final String label;
  final int initialValue;
  final int defaultNextValue;
  final String helperText;
  final ValueChanged<int?> onChanged;

  @override
  State<_PromptCounterInput> createState() => _PromptCounterInputState();
}

class _PromptCounterInputState extends State<_PromptCounterInput> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue.toString());
  }

  @override
  void didUpdateWidget(covariant _PromptCounterInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fieldKey != widget.fieldKey) {
      _ctrl.text = widget.initialValue.toString();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        helperMaxLines: 2,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: (raw) {
        final parsed = int.tryParse(raw.trim());
        if (parsed == null || parsed == widget.defaultNextValue) {
          widget.onChanged(null);
        } else {
          widget.onChanged(parsed);
        }
      },
    );
  }
}
