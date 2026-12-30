/// Inspector widgets for `promptAtPrint` touch toggle and `{{counter:...}}`
/// defaults (`startValue`, `step`, `padWidth`, `prefix`, `suffix`).
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../core/widgets/touch_inputs.dart';
import 'designer_controller.dart';
import 'designer_palette_layers_pane.dart';

/// Displays the `Yazdırma Ekranında İste` segmented tab toggle (ONLY for
/// elements containing `{{variable}}` or `{{counter:...}}`) and counter default
/// editors for any `{{counter:...}}` tokens referenced by [element].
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
    final computedFields = state.baseTemplate.computedFields;
    final fieldKeys = _varEngine
        .extractFieldKeys([element], computedFields: computedFields)
        .toList()
      ..sort();
    final counterKeys = _varEngine
        .extractCounterKeys([element], computedFields: computedFields)
        .toList()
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
          TouchBoolTabs(
            label: 'Yazdırma Ekranında İste',
            subtitle:
                'Yazdırırken bu ögedeki değişken / sayaç değerini sorar',
            value: element.promptAtPrint,
            falseLabel: 'Hayır',
            trueLabel: 'İste',
            trueIcon: Icons.edit_note,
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
      computedFields: state.baseTemplate.computedFields,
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

/// Reusable touch-friendly editor card for a single [CounterConfig].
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
          Draggable<CanvasDropPayload>(
            data: FieldTokenDropPayload(
              name: 'Sayaç: $counterKey',
              textTemplate: '{{counter:$counterKey}}',
            ),
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              color: const Color(0xFF0284C7).withValues(alpha: 0.94),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.pin_outlined,
                      size: 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '{{counter:$counterKey}} ($p1)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: Tooltip(
              message: 'Tuvale sürükleyip bırakabilirsiniz',
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Icon(
                      Icons.drag_indicator,
                      size: 15,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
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
            ),
          ),
          const SizedBox(height: 8),
          TouchIntStepper(
            fieldKey: ValueKey('cnt_start_$counterKey'),
            label: 'Başlangıç Değeri',
            value: config.startValue,
            min: 0,
            compact: true,
            onChanged: (v) => onChanged(config.copyWith(startValue: v)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TouchIntStepper(
                  fieldKey: ValueKey('cnt_step_$counterKey'),
                  label: 'Artış',
                  value: config.step,
                  min: 1,
                  max: 1000,
                  compact: true,
                  onChanged: (v) => onChanged(config.copyWith(step: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TouchIntStepper(
                  fieldKey: ValueKey('cnt_pad_$counterKey'),
                  label: 'Hane',
                  value: config.padWidth,
                  min: 0,
                  max: 16,
                  compact: true,
                  onChanged: (v) => onChanged(config.copyWith(padWidth: v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: LiveTextField(
                  fieldKey: ValueKey('cnt_pre_$counterKey'),
                  initialValue: config.prefix,
                  decoration: const InputDecoration(
                    labelText: 'Ön Ek',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => onChanged(config.copyWith(prefix: v)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: LiveTextField(
                  fieldKey: ValueKey('cnt_suf_$counterKey'),
                  initialValue: config.suffix,
                  decoration: const InputDecoration(
                    labelText: 'Son Ek',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => onChanged(config.copyWith(suffix: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
