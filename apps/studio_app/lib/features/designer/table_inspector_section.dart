/// Interactive TableElement & ImageElement property inspector sections (SRP)
/// using touch-friendly steppers, Word-style font sizing, and live cell editing.
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../core/widgets/touch_inputs.dart';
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
              child: TouchIntStepper(
                fieldKey: ValueKey('tbl_r_${element.id}'),
                label: 'Satır',
                value: element.rows,
                min: 1,
                max: 12,
                compact: true,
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
                    coalesceKey: 'tbl:${element.id}:rows',
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TouchIntStepper(
                fieldKey: ValueKey('tbl_c_${element.id}'),
                label: 'Sütun',
                value: element.columns,
                min: 1,
                max: 8,
                compact: true,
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
                    coalesceKey: 'tbl:${element.id}:cols',
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TouchFontSizeField(
          fieldKey: ValueKey('tbl_fs_${element.id}'),
          label: 'Tablo Yazı Boyutu (pt)',
          valuePt: element.fontSizePt,
          onChanged: (pt) => ctrl.updateElementProperties(
            element.id,
            {ElementPropertyKeys.fontSizePt: pt},
            description: 'Tablo yazı boyutunu değiştir',
            coalesceKey: 'tbl:${element.id}:fs',
          ),
        ),
        const SizedBox(height: 10),
        TouchNumberStepper(
          fieldKey: ValueKey('tbl_bw_${element.id}'),
          label: 'Çizgi Kalınlığı (mm)',
          value: DotConverter.umToMm(element.borderWidthUm),
          step: 0.1,
          min: 0.1,
          max: 5.0,
          decimals: 2,
          unit: 'mm',
          onChanged: (mm) => ctrl.updateElementProperties(
            element.id,
            {ElementPropertyKeys.borderWidthUm: DotConverter.mmToUm(mm)},
            description: 'Tablo çizgi kalınlığını değiştir',
            coalesceKey: 'tbl:${element.id}:bw',
          ),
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
                    child: LiveTextField(
                      fieldKey: ValueKey('cell_${element.id}_${r}_$c'),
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
                      onChanged: (val) {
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
                          coalesceKey: 'tbl:${element.id}:cell:$r:$c',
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
            element.base64Data.isEmpty
                ? 'Logo / Görsel Yükle'
                : 'Görseli Değiştir',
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
        const SizedBox(height: 12),
        TouchSegmentedTabs<ImageDitheringMode>(
          label: 'Termal 1-Bit Dönüşüm',
          value: element.ditheringMode,
          options: const [
            TouchTabOption(
              value: ImageDitheringMode.floydSteinberg,
              label: 'Floyd-Steinberg',
            ),
            TouchTabOption(
              value: ImageDitheringMode.threshold,
              label: 'Keskin Eşik',
            ),
          ],
          onChanged: (mode) => ctrl.updateElementProperties(element.id, {
            ElementPropertyKeys.ditheringMode: mode.name,
          }),
        ),
        const SizedBox(height: 10),
        TouchIntStepper(
          fieldKey: ValueKey('img_thr_${element.id}'),
          label: 'Siyah/Beyaz Eşik',
          value: element.threshold,
          min: 10,
          max: 245,
          step: 5,
          compact: true,
          onChanged: (v) => ctrl.updateElementProperties(
            element.id,
            {ElementPropertyKeys.threshold: v},
            description: 'Görsel eşiğini değiştir',
            coalesceKey: 'img:${element.id}:thr',
          ),
        ),
        Slider(
          value: element.threshold.toDouble().clamp(10, 245),
          min: 10,
          max: 245,
          divisions: 47,
          onChanged: (v) {
            ctrl.updateElementProperties(
              element.id,
              {ElementPropertyKeys.threshold: v.round()},
              description: 'Görsel eşiğini değiştir',
              coalesceKey: 'img:${element.id}:thr',
            );
          },
        ),
      ],
    );
  }
}
