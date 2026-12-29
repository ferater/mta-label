/// Interactive TableElement & ImageElement property inspector sections (SRP).
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'designer_controller.dart';

/// Pure immutable helper resizing a 2D cell grid without losing existing cells.
List<List<String>> resizeTableMatrix(
  List<List<String>> current,
  int nextRows,
  int nextCols,
) {
  final rCount = nextRows.clamp(1, 12);
  final cCount = nextCols.clamp(1, 8);
  return List<List<String>>.generate(rCount, (r) {
    return List<String>.generate(cCount, (c) {
      if (r < current.length && c < current[r].length) {
        return current[r][c];
      }
      return '';
    }, growable: false);
  }, growable: false);
}

/// Pure immutable helper updating a single cell value in a 2D cell matrix.
List<List<String>> updateTableCell(
  List<List<String>> current,
  int row,
  int col,
  String value,
) {
  return [
    for (var r = 0; r < current.length; r++)
      [
        for (var c = 0; c < current[r].length; c++)
          if (r == row && c == col) value else current[r][c],
      ],
  ];
}

/// Inspector section for editing [TableElement] dimensions, styling, and cells.
class TableInspectorSection extends StatelessWidget {
  const TableInspectorSection({
    super.key,
    required this.element,
    required this.ctrl,
  });

  final TableElement element;
  final DesignerController ctrl;

  @override
  Widget build(BuildContext context) {
    final matrix = resizeTableMatrix(
      element.cellData,
      element.rows,
      element.columns,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _StepperBox(
                label: 'Satır',
                value: element.rows,
                min: 1,
                max: 12,
                onChanged: (nextRows) {
                  ctrl.updateElementProperties(
                    element.id,
                    {
                      ElementPropertyKeys.rows: nextRows,
                      ElementPropertyKeys.cellData: resizeTableMatrix(
                        matrix,
                        nextRows,
                        element.columns,
                      ),
                    },
                    description: 'Tablo satır sayısını değiştir',
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StepperBox(
                label: 'Sütun',
                value: element.columns,
                min: 1,
                max: 8,
                onChanged: (nextCols) {
                  ctrl.updateElementProperties(
                    element.id,
                    {
                      ElementPropertyKeys.columns: nextCols,
                      ElementPropertyKeys.cellData: resizeTableMatrix(
                        matrix,
                        element.rows,
                        nextCols,
                      ),
                    },
                    description: 'Tablo sütun sayısını değiştir',
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                key: ValueKey('tbl_fs_${element.id}_${element.fontSizePt}'),
                initialValue: element.fontSizePt.toStringAsFixed(1),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Font (pt)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onFieldSubmitted: (v) {
                  final pt = double.tryParse(v.replaceAll(',', '.'));
                  if (pt != null && pt >= 4) {
                    ctrl.updateElementProperties(element.id, {
                      ElementPropertyKeys.fontSizePt: pt,
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                key: ValueKey('tbl_bw_${element.id}_${element.borderWidthUm}'),
                initialValue: DotConverter.umToMm(
                  element.borderWidthUm,
                ).toStringAsFixed(2),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Çizgi (mm)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onFieldSubmitted: (v) {
                  final mm = double.tryParse(v.replaceAll(',', '.'));
                  if (mm != null && mm >= 0.1) {
                    ctrl.updateElementProperties(element.id, {
                      ElementPropertyKeys.borderWidthUm: DotConverter.mmToUm(mm),
                    });
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'HÜCRE İÇERİKLERİ ({{alan}} destekli)',
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < matrix.length; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (var c = 0; c < matrix[r].length; c++) ...[
                  if (c > 0) const SizedBox(width: 4),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey(
                        'cell_${element.id}_${r}_${c}_${matrix[r][c]}',
                      ),
                      initialValue: matrix[r][c],
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'R${r + 1}C${c + 1}',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      onFieldSubmitted: (val) {
                        ctrl.updateElementProperties(
                          element.id,
                          {
                            ElementPropertyKeys.cellData: updateTableCell(
                              matrix,
                              r,
                              c,
                              val,
                            ),
                          },
                          description: 'Tablo hücresini düzenle',
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Inspector section for uploading/replacing an [ImageElement] & configuring
/// 1-bit monochrome thermal dithering.
class ImageInspectorSection extends StatelessWidget {
  const ImageInspectorSection({
    super.key,
    required this.element,
    required this.ctrl,
  });

  final ImageElement element;
  final DesignerController ctrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.tonalIcon(
          onPressed: () async {
            final picked = await FilePicker.platform.pickFiles(
              withData: true,
              type: FileType.custom,
              allowedExtensions: const ['png', 'jpg', 'jpeg', 'bmp', 'webp'],
            );
            if (picked == null || picked.files.isEmpty) return;
            final file = picked.files.first;
            final bytes = file.bytes;
            if (bytes == null || bytes.isEmpty) return;
            ctrl.updateElementProperties(
              element.id,
              {
                ElementPropertyKeys.assetId: file.name,
                ElementPropertyKeys.base64Data: base64Encode(bytes),
              },
              description: 'Görsel / logo değiştir',
            );
          },
          icon: const Icon(Icons.upload_file, size: 18),
          label: Text(
            element.base64Data.isEmpty ? 'Logo / Görsel Yükle' : 'Görseli Değiştir',
          ),
        ),
        if (element.assetId.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Dosya: ${element.assetId}',
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const SizedBox(height: 10),
        DropdownButtonFormField<ImageDitheringMode>(
          key: ValueKey('dith_${element.id}_${element.ditheringMode.name}'),
          initialValue: element.ditheringMode,
          decoration: const InputDecoration(
            labelText: 'Termal 1-Bit Dönüşüm (Dithering)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: ImageDitheringMode.floydSteinberg,
              child: Text('Floyd-Steinberg (Fotoğraf / Gri Ton)'),
            ),
            DropdownMenuItem(
              value: ImageDitheringMode.threshold,
              child: Text('Keskin Eşik (Logo / İkon)'),
            ),
          ],
          onChanged: (mode) {
            if (mode != null) {
              ctrl.updateElementProperties(element.id, {
                ElementPropertyKeys.ditheringMode: mode.name,
              });
            }
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Siyah/Beyaz Eşik:', style: TextStyle(fontSize: 12)),
            const Spacer(),
            Text('${element.threshold}', style: const TextStyle(fontSize: 12)),
          ],
        ),
        Slider(
          value: element.threshold.toDouble().clamp(0, 255),
          min: 10,
          max: 245,
          divisions: 47,
          onChanged: (v) {
            ctrl.updateElementProperties(
              element.id,
              {ElementPropertyKeys.threshold: v.round()},
              description: 'Görsel eşiğini değiştir',
            );
          },
        ),
      ],
    );
  }
}

class _StepperBox extends StatelessWidget {
  const _StepperBox({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontSize: 12)),
          const Spacer(),
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 24, height: 24),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove, size: 16),
            onPressed: value > min ? () => onChanged(value - 1) : null,
          ),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w600)),
          IconButton(
            constraints: const BoxConstraints.tightFor(width: 24, height: 24),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add, size: 16),
            onPressed: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}
