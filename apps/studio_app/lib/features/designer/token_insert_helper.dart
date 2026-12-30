/// Touch-friendly no-code token insertion helper (`+ Değişken`, `+ Tarih / SKT`,
/// `+ Sayaç`, `+ Hesaplanan`) attached to Text & Barcode fields in Designer.
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../core/widgets/touch_inputs.dart';
import 'computed_fields_section.dart';
import 'designer_controller.dart';

/// Compact wrap of touch buttons that insert `{{...}}` tokens without needing
/// to memorize placeholder syntax.
class TokenInsertBar extends StatelessWidget {
  const TokenInsertBar({
    super.key,
    required this.state,
    required this.ctrl,
    required this.onInsertToken,
  });

  final DesignerState state;
  final DesignerController ctrl;
  final ValueChanged<String> onInsertToken;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _QuickTokenButton(
          icon: Icons.calendar_today_outlined,
          label: '+ Tarih / SKT',
          onTap: () => _openDateSktDialog(context),
        ),
        _QuickTokenButton(
          icon: Icons.data_object,
          label: '+ Değişken',
          onTap: () => _openVariablePicker(context),
        ),
        _QuickTokenButton(
          icon: Icons.pin_outlined,
          label: '+ Sayaç',
          onTap: () => _openCounterPicker(context),
        ),
        _QuickTokenButton(
          icon: Icons.functions,
          label: '+ Hesaplanan',
          onTap: () => _openComputedPicker(context),
        ),
      ],
    );
  }

  Future<void> _openDateSktDialog(BuildContext context) async {
    final token = await showDialog<String>(
      context: context,
      builder: (ctx) => const _DateSktBuilderDialog(),
    );
    if (token != null && token.isNotEmpty) {
      onInsertToken(token);
    }
  }

  Future<void> _openVariablePicker(BuildContext context) async {
    const varEngine = VariableEngine();
    final existingKeys = <String>{
      ...varEngine.extractFieldKeys(
        state.baseTemplate.elements.values,
        computedFields: state.baseTemplate.computedFields,
      ),
      ...state.baseTemplate.defaultFieldValues.keys,
      'product_name',
      'sku',
      'gtin',
      'lot',
      'skt',
      'raf_omru',
    }.toList()
      ..sort();

    final nameCtrl = TextEditingController();
    final defCtrl = TextEditingController();

    final token = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Değişken Alan Ekle'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Mevcut veya sık kullanılan alanlar (tıkla ekle):',
                  style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final key in existingKeys)
                      ActionChip(
                        label: Text('{{$key}}'),
                        onPressed: () => Navigator.pop(ctx, '{{$key}}'),
                      ),
                  ],
                ),
                const Divider(height: 24),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Veya Yeni Değişken Adı (ör. uretim_yili)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: defCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Satır İçi Varsayılan (Opsiyonel)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final k = nameCtrl.text
                  .trim()
                  .replaceAll(RegExp(r'\s+'), '_')
                  .replaceAll(RegExp(r'[{}]'), '');
              if (k.isEmpty) return;
              final d = defCtrl.text.trim();
              Navigator.pop(ctx, d.isEmpty ? '{{$k}}' : '{{$k|$d}}');
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    defCtrl.dispose();
    if (token != null && token.isNotEmpty) {
      onInsertToken(token);
    }
  }

  Future<void> _openCounterPicker(BuildContext context) async {
    const varEngine = VariableEngine();
    final existing = <String>{
      ...varEngine.extractCounterKeys(
        state.baseTemplate.elements.values,
        computedFields: state.baseTemplate.computedFields,
      ),
      ...state.baseTemplate.counterDefaults.keys,
      'serial',
      'sira',
    }.toList()
      ..sort();

    final keyCtrl = TextEditingController();
    final token = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Seri Sayaç Ekle'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final k in existing)
                    ActionChip(
                      label: Text('{{counter:$k}}'),
                      onPressed: () => Navigator.pop(ctx, '{{counter:$k}}'),
                    ),
                ],
              ),
              const Divider(height: 22),
              TextField(
                controller: keyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Veya Yeni Sayaç Adı (ör. koli_no)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final k = keyCtrl.text
                  .trim()
                  .replaceAll(RegExp(r'\s+'), '_')
                  .replaceAll(RegExp(r'[{}]'), '');
              if (k.isEmpty) return;
              Navigator.pop(ctx, '{{counter:$k}}');
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    keyCtrl.dispose();
    if (token != null && token.isNotEmpty) {
      onInsertToken(token);
    }
  }

  Future<void> _openComputedPicker(BuildContext context) async {
    final defined = state.baseTemplate.computedFields;
    if (defined.isEmpty) {
      final created = await showComputedFieldBuilderDialog(
        context: context,
        state: state,
      );
      if (created != null) {
        ctrl.upsertComputedField(
          created.definition,
          seedDefaults: created.seedDefaults,
        );
        onInsertToken('{{${created.definition.key}}}');
      }
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hesaplanan Alan Ekle'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final entry in defined.entries)
                    ActionChip(
                      avatar: const Icon(Icons.functions, size: 15),
                      label: Text(
                        entry.value.label.isNotEmpty
                            ? '${entry.value.label} ({{${entry.key}}})'
                            : '{{${entry.key}}}',
                      ),
                      onPressed: () => Navigator.pop(ctx, '{{${entry.key}}}'),
                    ),
                ],
              ),
              const Divider(height: 22),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.pop(ctx, '__CREATE_NEW__'),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Yeni Hesaplanan Alan Oluştur'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
        ],
      ),
    );

    if (action == '__CREATE_NEW__') {
      if (!context.mounted) return;
      final created = await showComputedFieldBuilderDialog(
        context: context,
        state: state,
      );
      if (created != null) {
        ctrl.upsertComputedField(
          created.definition,
          seedDefaults: created.seedDefaults,
        );
        onInsertToken('{{${created.definition.key}}}');
      }
    } else if (action != null && action.isNotEmpty) {
      onInsertToken(action);
    }
  }
}

class _QuickTokenButton extends StatelessWidget {
  const _QuickTokenButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
    );
  }
}

enum _DateOffsetMode { today, fixedOffset, fieldShelfLife }

class _DateSktBuilderDialog extends StatefulWidget {
  const _DateSktBuilderDialog();

  @override
  State<_DateSktBuilderDialog> createState() => _DateSktBuilderDialogState();
}

class _DateSktBuilderDialogState extends State<_DateSktBuilderDialog> {
  static const _varEngine = VariableEngine();

  _DateOffsetMode _mode = _DateOffsetMode.fixedOffset;
  int _amount = 90;
  String _unit = 'd'; // d, w, M, y
  String _format = 'dd.MM.yyyy';
  String _shelfLifeField = 'raf_omru';
  int _shelfLifeDefault = 90;

  String _buildToken() {
    switch (_mode) {
      case _DateOffsetMode.today:
        return '{{date:$_format}}';
      case _DateOffsetMode.fixedOffset:
        if (_amount == 0) return '{{date:$_format}}';
        final sign = _amount >= 0 ? '+' : '';
        return '{{date$sign$_amount$_unit:$_format}}';
      case _DateOffsetMode.fieldShelfLife:
        final key = _shelfLifeField.trim().isEmpty
            ? 'raf_omru'
            : _shelfLifeField.trim();
        return '{{date+{{$key|$_shelfLifeDefault}}$_unit:$_format}}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final token = _buildToken();
    final preview = _varEngine.evaluate(token);

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.calendar_today_outlined, size: 20),
          SizedBox(width: 8),
          Text('Tarih / SKT Ekle'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Önizleme: $preview',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      token,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TouchSegmentedTabs<_DateOffsetMode>(
                label: 'Hesaplama Türü',
                value: _mode,
                options: const [
                  TouchTabOption(value: _DateOffsetMode.today, label: 'Bugün'),
                  TouchTabOption(
                    value: _DateOffsetMode.fixedOffset,
                    label: 'Sabit Süre',
                  ),
                  TouchTabOption(
                    value: _DateOffsetMode.fieldShelfLife,
                    label: 'Raf Ömrü Alanı',
                  ),
                ],
                onChanged: (m) => setState(() => _mode = m),
              ),
              if (_mode == _DateOffsetMode.fixedOffset) ...[
                const SizedBox(height: 12),
                TouchIntStepper(
                  label: 'Süre Miktarı',
                  value: _amount,
                  min: -3650,
                  max: 3650,
                  onChanged: (v) => setState(() => _amount = v),
                ),
                const SizedBox(height: 8),
                TouchSegmentedTabs<String>(
                  label: 'Birim',
                  value: _unit,
                  options: const [
                    TouchTabOption(value: 'd', label: 'Gün'),
                    TouchTabOption(value: 'w', label: 'Hafta'),
                    TouchTabOption(value: 'M', label: 'Ay'),
                    TouchTabOption(value: 'y', label: 'Yıl'),
                  ],
                  onChanged: (u) => setState(() => _unit = u),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in const [
                      (30, 'd', '30 Gün'),
                      (90, 'd', '90 Gün'),
                      (6, 'M', '6 Ay'),
                      (1, 'y', '1 Yıl'),
                      (2, 'y', '2 Yıl'),
                    ])
                      ActionChip(
                        label: Text(
                          preset.$3,
                          style: const TextStyle(fontSize: 11),
                        ),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _amount = preset.$1;
                          _unit = preset.$2;
                        }),
                      ),
                  ],
                ),
              ],
              if (_mode == _DateOffsetMode.fieldShelfLife) ...[
                const SizedBox(height: 12),
                LiveTextField(
                  fieldKey: const ValueKey('skt_field_name'),
                  initialValue: _shelfLifeField,
                  decoration: const InputDecoration(
                    labelText: 'Raf Ömrü Değişken Adı',
                    hintText: 'ör. raf_omru',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _shelfLifeField = v),
                ),
                const SizedBox(height: 10),
                TouchIntStepper(
                  label: 'Varsayılan Raf Ömrü',
                  value: _shelfLifeDefault,
                  min: 0,
                  max: 3650,
                  onChanged: (v) => setState(() => _shelfLifeDefault = v),
                ),
                const SizedBox(height: 8),
                TouchSegmentedTabs<String>(
                  label: 'Birim',
                  value: _unit,
                  options: const [
                    TouchTabOption(value: 'd', label: 'Gün'),
                    TouchTabOption(value: 'w', label: 'Hafta'),
                    TouchTabOption(value: 'M', label: 'Ay'),
                    TouchTabOption(value: 'y', label: 'Yıl'),
                  ],
                  onChanged: (u) => setState(() => _unit = u),
                ),
              ],
              const SizedBox(height: 12),
              TouchSegmentedTabs<String>(
                label: 'Tarih Formatı',
                value: _format,
                options: const [
                  TouchTabOption(value: 'dd.MM.yyyy', label: 'GG.AA.YYYY'),
                  TouchTabOption(value: 'MM.yyyy', label: 'AA.YYYY'),
                  TouchTabOption(value: 'yyMMdd', label: 'YYAAGG'),
                  TouchTabOption(value: 'yy', label: 'YY'),
                  TouchTabOption(value: 'MM', label: 'AA'),
                ],
                onChanged: (f) => setState(() => _format = f),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, token),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Metne Ekle'),
        ),
      ],
    );
  }
}
