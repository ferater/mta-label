/// Shared print-time prompt panel for variables marked `promptAtPrint` and
/// counter start-value overrides with `persistCounterOverrides` toggle.
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../core/widgets/touch_inputs.dart';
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
    final base = effective.baseTemplate;
    final variant = effective.variant;
    final computedFields = base.computedFields;

    final promptFields = _varEngine.extractPromptFieldKeys(
      effective.elements,
      computedFields: computedFields,
    );
    final sortedFields = promptFields.toList()..sort();

    final allCounterKeys = _varEngine
        .extractCounterKeys(
          effective.elements,
          printableOnly: true,
          computedFields: computedFields,
        )
        .toList()
      ..sort();
    final promptCounterKeys = _varEngine.extractPromptCounterKeys(
      effective.elements,
      computedFields: computedFields,
    );

    if (sortedFields.isEmpty && allCounterKeys.isEmpty) {
      return const SizedBox.shrink();
    }

    final safeCopies = copies < 1 ? 1 : copies;
    final liveMergedFields = <String, String>{
      ...base.defaultFieldValues,
      ...?variant?.fieldValues,
      ...fieldOverrides,
    };
    final liveCounters = <String, String>{
      for (final key in allCounterKeys)
        key: () {
          final status = resolveCounterStatus(
            key: key,
            scope: counterScope,
            base: base,
            variant: variant,
            serverCounters: serverCounters,
            isPrompted: promptCounterKeys.contains(key),
          );
          final start = counterStartOverrides[key] ?? status.nextValue;
          return status.config.formatValue(start);
        }(),
    };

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
              label: computedFields.containsKey(key)
                  ? '${variableDisplayLabel(key)} (Otomatik — İsteğe Bağlı Geçersiz Kıl)'
                  : variableDisplayLabel(key),
              hintText: computedFields.containsKey(key)
                  ? 'Otomatik hesaplanan: ${_varEngine.evaluateComputedField(computedFields[key]!, fields: liveMergedFields, counterValues: liveCounters)}'
                  : null,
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
          TouchBoolTabs(
            label: 'Sayacı bu değerden devam ettir',
            subtitle:
                'Devam Ettir açıkken başarılı baskı sonrası sayaç güncellenir. '
                'Yazdırma başarısız olursa sayaç otomatik korunur.',
            value: persistCounterOverrides,
            falseLabel: 'Tek Seferlik',
            trueLabel: 'Devam Ettir',
            onChanged: onPersistChanged,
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

    return TouchIntStepper(
      fieldKey: ValueKey(
        'pc_${effective.baseTemplate.id}_${effective.variant?.id ?? 'base'}_${counterScope.name}_${status.key}_${status.nextValue}',
      ),
      label: status.isPrompted
          ? 'Sayaç: ${status.key} (Başlangıç — İstenen)'
          : 'Sayaç: ${status.key} (Başlangıç Değeri)',
      value: effectiveStart,
      min: 0,
      step: status.config.step,
      compact: compact,
      helperText: '$statusHint  |  Basılacak: $rangePreview',
      onChanged: (val) => onCounterStartChanged(
        status.key,
        val == status.nextValue ? null : val,
      ),
    );
  }
}

class _PromptTextInput extends StatefulWidget {
  const _PromptTextInput({
    required this.fieldKey,
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.hintText,
  });

  final Key fieldKey;
  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final String? hintText;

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
        hintText: widget.hintText,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: widget.onChanged,
    );
  }
}
