/// Touch-friendly picker for selecting which BaseTemplate fields appear in
/// Print History summary badges and per-template dynamic columns.
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

class HistoryFieldsPickerSection extends StatelessWidget {
  const HistoryFieldsPickerSection({
    super.key,
    required this.base,
    required this.selectedFields,
    required this.onChanged,
    this.compact = false,
  });

  final BaseTemplate base;
  final List<String> selectedFields;
  final ValueChanged<List<String>> onChanged;
  final bool compact;

  static const _varEngine = VariableEngine();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final candidates = <String>{
      ..._varEngine.extractHistoryCandidateFields(base),
      ...selectedFields,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.view_column_outlined, size: 16, color: cs.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Geçmiş Tablosu Alanları (${selectedFields.length})',
                style: theme.textTheme.labelLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selectedFields.isNotEmpty)
              TextButton(
                onPressed: () => onChanged(const []),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Temizle', style: TextStyle(fontSize: 12)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Seçili alanlar "Tüm Şablonlar" görünümünde özet rozet, bu şablon filtrelendiğinde tablo sütunu olarak görünür.',
          style: TextStyle(
            fontSize: compact ? 11 : 11.5,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (candidates.isEmpty)
          Text(
            'Şablonda henüz değişken veya hesaplanan alan bulunmuyor.',
            style: TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: cs.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final key in candidates)
                _buildFieldChip(
                  context: context,
                  keyName: key,
                  isComputed: base.computedFields.containsKey(key),
                  orderIndex: selectedFields.indexOf(key),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildFieldChip({
    required BuildContext context,
    required String keyName,
    required bool isComputed,
    required int orderIndex,
  }) {
    final isSelected = orderIndex >= 0;
    final labelText = isSelected ? '${orderIndex + 1}. $keyName' : keyName;
    return FilterChip(
      selected: isSelected,
      avatar: isComputed
          ? const Icon(Icons.functions, size: 15)
          : const Icon(Icons.data_object, size: 14),
      label: Text(labelText, style: const TextStyle(fontSize: 12)),
      visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      onSelected: (checked) {
        final next = List<String>.from(selectedFields);
        if (checked) {
          if (!next.contains(keyName)) next.add(keyName);
        } else {
          next.remove(keyName);
        }
        onChanged(List<String>.unmodifiable(next));
      },
    );
  }
}
