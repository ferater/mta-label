/// Right Property Inspector pane (single element, multi-select anchor summary, & media).
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../products/products_screen.dart';
import 'canvas_geometry.dart';
import 'counter_inspector_section.dart';
import 'designer_controller.dart';
import 'table_inspector_section.dart';

class DesignerInspectorPane extends StatelessWidget {
  const DesignerInspectorPane({
    super.key,
    required this.state,
    required this.ctrl,
    required this.onPromoteSelected,
    this.printers = const [],
  });

  final DesignerState state;
  final DesignerController ctrl;
  final VoidCallback? onPromoteSelected;
  final List<PrinterProfile> printers;

  @override
  Widget build(BuildContext context) {
    final selCount = state.selectedElementIds.length;
    if (selCount > 1) {
      final anchorEl = state.effective.elements
          .where((e) => e.id == state.anchorElementId)
          .firstOrNull;
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
            '$selCount Öge Seçili',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          if (anchorEl != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF10B981)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.anchor, size: 15, color: Color(0xFF10B981)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Sabit Referans (Son Seçilen): ${anchorEl.name}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'Hizalama yaparken son seçilen (yeşil çerçeveli) öge sabit kalır, '
            'diğer seçili ögeler ona göre hizalanır.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () => ctrl.alignSelected(AlignmentAction.left),
                icon: const Icon(Icons.align_horizontal_left, size: 16),
                label: const Text('Sol'),
              ),
              OutlinedButton.icon(
                onPressed: () => ctrl.alignSelected(AlignmentAction.centerH),
                icon: const Icon(Icons.align_horizontal_center, size: 16),
                label: const Text('Y. Orta'),
              ),
              OutlinedButton.icon(
                onPressed: () => ctrl.alignSelected(AlignmentAction.right),
                icon: const Icon(Icons.align_horizontal_right, size: 16),
                label: const Text('Sağ'),
              ),
              OutlinedButton.icon(
                onPressed: () => ctrl.alignSelected(AlignmentAction.top),
                icon: const Icon(Icons.align_vertical_top, size: 16),
                label: const Text('Üst'),
              ),
              OutlinedButton.icon(
                onPressed: () => ctrl.alignSelected(AlignmentAction.centerV),
                icon: const Icon(Icons.align_vertical_center, size: 16),
                label: const Text('D. Orta'),
              ),
              OutlinedButton.icon(
                onPressed: () => ctrl.alignSelected(AlignmentAction.bottom),
                icon: const Icon(Icons.align_vertical_bottom, size: 16),
                label: const Text('Alt'),
              ),
              if (selCount >= 3) ...[
                OutlinedButton.icon(
                  onPressed: () =>
                      ctrl.alignSelected(AlignmentAction.distributeH),
                  icon: const Icon(Icons.view_column_outlined, size: 16),
                  label: const Text('Yatay Dağıt'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      ctrl.alignSelected(AlignmentAction.distributeV),
                  icon: const Icon(Icons.view_agenda_outlined, size: 16),
                  label: const Text('Dikey Dağıt'),
                ),
              ],
            ],
          ),
          const Divider(height: 24),
          FilledButton.tonalIcon(
            onPressed: ctrl.deleteSelectedElements,
            icon: const Icon(Icons.delete_outline),
            label: Text('$selCount Ögeyi Sil'),
          ),
        ],
      );
    }

    final el = state.selectedElement;
    if (el == null) {
      if (state.isEditingVariant) {
        return _ProductDataInspector(
          state: state,
          ctrl: ctrl,
          printers: printers,
          onPromoteToBase: onPromoteSelected,
        );
      }
      return _MediaInspector(state: state, ctrl: ctrl, printers: printers);
    }

    final isOverridden = state.effective.isElementOverridden(el.id);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                el.name,
                style: Theme.of(context).textTheme.titleMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'En Öne Getir',
              icon: const Icon(Icons.flip_to_front, size: 18),
              onPressed: () => ctrl.moveLayerToEdge(el.id, toFront: true),
            ),
            IconButton(
              tooltip: 'En Arkaya Gönder',
              icon: const Icon(Icons.flip_to_back, size: 18),
              onPressed: () => ctrl.moveLayerToEdge(el.id, toFront: false),
            ),
            if (isOverridden && state.isEditingVariant)
              IconButton(
                tooltip: "Tüm ögeyi Base'e sıfırla",
                icon: const Icon(Icons.restart_alt, size: 20),
                onPressed: () => ctrl.resetElementToBase(el.id),
              ),
          ],
        ),
        if (isOverridden && state.isEditingVariant) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFF59E0B)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    "Base'den farklı özellikler var",
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: onPromoteSelected,
                  child: const Text("Base'e Kaydet"),
                ),
              ],
            ),
          ),
        ],
        _mmField(el.id, ElementPropertyKeys.xUm, 'X (mm)', el.xUm),
        _mmField(el.id, ElementPropertyKeys.yUm, 'Y (mm)', el.yUm),
        _mmField(el.id, ElementPropertyKeys.widthUm, 'Genişlik (mm)', el.widthUm),
        _mmField(
          el.id,
          ElementPropertyKeys.heightUm,
          'Yükseklik (mm)',
          el.heightUm,
        ),
        const SizedBox(height: 8),
        if (el is BarcodeElement) ...[
          DropdownButtonFormField<int>(
            key: ValueKey('rot_${el.id}_${el.rotation.degrees}'),
            initialValue: el.rotation.degrees,
            decoration: _propDecoration(
              el.id,
              ElementPropertyKeys.rotation,
              'Döndürme (Barkod)',
            ),
            items: const [
              DropdownMenuItem(value: 0, child: Text('0°')),
              DropdownMenuItem(value: 90, child: Text('90°')),
              DropdownMenuItem(value: 180, child: Text('180°')),
              DropdownMenuItem(value: 270, child: Text('270°')),
            ],
            onChanged: (deg) {
              if (deg != null) {
                ctrl.updateElementProperties(el.id, {
                  ElementPropertyKeys.rotation: deg.toDouble(),
                });
              }
            },
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Barkodlar tarayıcı uyumluluğu için 90° adımlı döner.',
              style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
            ),
          ),
        ] else ...[
          _CommitOnBlurTextField(
            fieldKey: ValueKey('rot_free_${el.id}_${el.rotationDegrees}'),
            initialValue: el.rotationDegrees == el.rotationDegrees.roundToDouble()
                ? el.rotationDegrees.round().toString()
                : el.rotationDegrees.toStringAsFixed(1),
            decoration: _propDecoration(
              el.id,
              ElementPropertyKeys.rotation,
              'Döndürme Açısı (0°–359°)',
            ),
            keyboardType: TextInputType.number,
            onCommit: (val) {
              final parsed = double.tryParse(val.replaceAll(',', '.'));
              if (parsed != null) {
                final norm = LabelRotation.normalizeDegrees(parsed);
                ctrl.updateElementProperties(
                  el.id,
                  {ElementPropertyKeys.rotation: norm},
                  description: 'Ögeyi döndür (${norm.round()}°)',
                );
              }
            },
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final preset in const [0, 90, 180, 270])
                ChoiceChip(
                  label: Text('$preset°', style: const TextStyle(fontSize: 11)),
                  visualDensity: VisualDensity.compact,
                  selected: (el.rotationDegrees - preset).abs() < 0.5,
                  onSelected: (_) => ctrl.updateElementProperties(
                    el.id,
                    {ElementPropertyKeys.rotation: preset.toDouble()},
                    description: 'Ögeyi döndür ($preset°)',
                  ),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Tuval üstündeki döndürme tutamacını sürükleyebilirsiniz (Shift: 15°).',
              style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
            ),
          ),
        ],
        const Divider(height: 24),
        if (el is TextElement) ...[
          _CommitOnBlurTextField(
            fieldKey: ValueKey('txt_${el.id}_${el.text}'),
            initialValue: el.text,
            maxLines: 3,
            decoration: _propDecoration(
              el.id,
              ElementPropertyKeys.text,
              'Metin / Değişken ({{alan}} veya {{alan|varsayılan}})',
            ),
            onCommit: (val) => ctrl.updateElementProperties(el.id, {
              ElementPropertyKeys.text: val,
            }),
          ),
          const SizedBox(height: 10),
          _CommitOnBlurTextField(
            fieldKey: ValueKey('fs_${el.id}_${el.fontSizePt}'),
            initialValue: el.fontSizePt.toStringAsFixed(1),
            decoration: _propDecoration(
              el.id,
              ElementPropertyKeys.fontSizePt,
              'Yazı Boyutu (pt)',
            ),
            keyboardType: TextInputType.number,
            onCommit: (val) {
              final pt = double.tryParse(val.replaceAll(',', '.'));
              if (pt != null && pt >= 4) {
                ctrl.updateElementProperties(el.id, {
                  ElementPropertyKeys.fontSizePt: pt,
                });
              }
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kalın (Bold)'),
            value: el.bold,
            onChanged: (v) => ctrl.updateElementProperties(el.id, {
              ElementPropertyKeys.bold: v,
            }),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ters Renk (Siyah Zemin)'),
            value: el.invertColors,
            onChanged: (v) => ctrl.updateElementProperties(el.id, {
              ElementPropertyKeys.invertColors: v,
            }),
          ),
          _ElementVariableDefaultsSection(
            element: el,
            state: state,
            ctrl: ctrl,
          ),
        ],
        if (el is BarcodeElement) ...[
          DropdownButtonFormField<BarcodeSymbology>(
            key: ValueKey('sym_${el.id}_${el.symbology.name}'),
            initialValue: el.symbology,
            decoration: _propDecoration(
              el.id,
              ElementPropertyKeys.symbology,
              'Barkod Türü',
            ),
            items: [
              for (final sym in BarcodeSymbology.values)
                DropdownMenuItem(value: sym, child: Text(sym.name)),
            ],
            onChanged: (sym) {
              if (sym != null) {
                ctrl.updateElementProperties(el.id, {
                  ElementPropertyKeys.symbology: sym.name,
                });
              }
            },
          ),
          const SizedBox(height: 10),
          _CommitOnBlurTextField(
            fieldKey: ValueKey('bdata_${el.id}_${el.data}'),
            initialValue: el.data,
            decoration: _propDecoration(
              el.id,
              ElementPropertyKeys.data,
              'Barkod Verisi / GS1 AI',
            ),
            onCommit: (val) => ctrl.updateElementProperties(el.id, {
              ElementPropertyKeys.data: val,
            }),
          ),
          const SizedBox(height: 10),
          if (el.symbology.is2D)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '2D barkod (QR / DataMatrix) boyutu, yukarıdaki Genişlik × Yükseklik (mm) kutusuna göre baskıda otomatik ölçeklenir.',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            )
          else
            _CommitOnBlurTextField(
              fieldKey: ValueKey('bmod_${el.id}_${el.moduleWidthDots}'),
              initialValue: el.moduleWidthDots.toString(),
              keyboardType: TextInputType.number,
              decoration: _propDecoration(
                el.id,
                ElementPropertyKeys.moduleWidthDots,
                'Çubuk / Modül Kalınlığı (dot)',
              ),
              onCommit: (val) {
                final dots = int.tryParse(val.trim());
                if (dots != null && dots >= 1 && dots <= 12) {
                  ctrl.updateElementProperties(el.id, {
                    ElementPropertyKeys.moduleWidthDots: dots,
                  });
                }
              },
            ),
          if (!el.symbology.is2D) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Altında Yazı (HRI)'),
              value: el.showHumanReadable,
              onChanged: (v) => ctrl.updateElementProperties(el.id, {
                ElementPropertyKeys.showHumanReadable: v,
              }),
            ),
            if (el.showHumanReadable) ...[
              _CommitOnBlurTextField(
                fieldKey: ValueKey(
                  'bhri_pt_${el.id}_${el.humanReadableFontSizePt}',
                ),
                initialValue: (el.humanReadableFontSizePt ?? 8.0)
                    .toStringAsFixed(1),
                keyboardType: TextInputType.number,
                decoration: _propDecoration(
                  el.id,
                  ElementPropertyKeys.humanReadableFontSizePt,
                  'Alt Yazı Boyutu (pt)',
                ),
                onCommit: (val) {
                  final pt = double.tryParse(val.replaceAll(',', '.'));
                  if (pt != null && pt >= 4.0 && pt <= 48.0) {
                    ctrl.updateElementProperties(el.id, {
                      ElementPropertyKeys.humanReadableFontSizePt: pt,
                    });
                  }
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Alt Yazı Kalın (Bold)'),
                value: el.humanReadableBold,
                onChanged: (v) => ctrl.updateElementProperties(el.id, {
                  ElementPropertyKeys.humanReadableBold: v,
                }),
              ),
              const SizedBox(height: 4),
              Text(
                'Alt Yazı Hizalama',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final entry in const [
                    (TextAlignment.left, 'Sol'),
                    (TextAlignment.center, 'Orta'),
                    (TextAlignment.right, 'Sağ'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      selected: el.humanReadableAlignment == entry.$1,
                      onSelected: (_) => ctrl.updateElementProperties(el.id, {
                        ElementPropertyKeys.humanReadableAlignment:
                            entry.$1.name,
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ],
          _ElementVariableDefaultsSection(
            element: el,
            state: state,
            ctrl: ctrl,
          ),
        ],
        if (el is ShapeElement) ...[
          _mmField(
            el.id,
            ElementPropertyKeys.strokeWidthUm,
            'Çizgi Kalınlığı (mm)',
            el.strokeWidthUm,
          ),
          if (el.shapeKind != ShapeKind.line)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('İçi Dolu (Dolgulu Şekil)'),
              subtitle: const Text(
                'Kapalıyken yalnızca kenarlıktan seçilir',
                style: TextStyle(fontSize: 11),
              ),
              value: el.filled,
              onChanged: (v) => ctrl.updateElementProperties(el.id, {
                ElementPropertyKeys.filled: v,
              }),
            ),
        ],
        if (el is ImageElement) ImageInspectorSection(element: el, ctrl: ctrl),
        if (el is TableElement) ...[
          TableInspectorSection(element: el, ctrl: ctrl),
          _ElementVariableDefaultsSection(
            element: el,
            state: state,
            ctrl: ctrl,
          ),
        ],
        ElementPromptAndCountersSection(
          element: el,
          state: state,
          ctrl: ctrl,
        ),
      ],
    );
  }

  Widget _mmField(String elementId, String propKey, String label, int currentUm) {
    final mm = DotConverter.umToMm(currentUm).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        key: ValueKey('${elementId}_${propKey}_$currentUm'),
        initialValue: mm,
        keyboardType: TextInputType.number,
        decoration: _propDecoration(elementId, propKey, label),
        onFieldSubmitted: (val) {
          final parsed = double.tryParse(val.replaceAll(',', '.'));
          if (parsed != null) {
            ctrl.updateElementProperties(elementId, {
              propKey: DotConverter.mmToUm(parsed),
            });
          }
        },
      ),
    );
  }

  InputDecoration _propDecoration(
    String elementId,
    String propKey,
    String label,
  ) {
    final overridden = state.effective.isPropertyOverridden(elementId, propKey);
    return InputDecoration(
      labelText: overridden ? "$label • Base'den farklı" : label,
      isDense: true,
      border: const OutlineInputBorder(),
      suffixIcon: overridden && state.isEditingVariant
          ? IconButton(
              tooltip: "Base'e sıfırla",
              icon: const Icon(Icons.undo, size: 16, color: Color(0xFFF59E0B)),
              onPressed: () => ctrl.resetPropertyToBase(elementId, propKey),
            )
          : null,
    );
  }
}

class _MediaInspector extends StatelessWidget {
  const _MediaInspector({
    required this.state,
    required this.ctrl,
    required this.printers,
  });

  final DesignerState state;
  final DesignerController ctrl;
  final List<PrinterProfile> printers;

  @override
  Widget build(BuildContext context) {
    final media = state.baseTemplate.media;
    final defaultPrinterId = printers.any(
      (p) => p.id == state.baseTemplate.defaultPrinterId,
    )
        ? state.baseTemplate.defaultPrinterId
        : null;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Base Şablon & Medya Ayarları',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          key: ValueKey('base_pr_${state.baseTemplate.id}_$defaultPrinterId'),
          initialValue: defaultPrinterId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Base Varsayılan Yazıcı',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(
              value: null,
              child: Text('Atanmamış', overflow: TextOverflow.ellipsis),
            ),
            for (final p in printers)
              DropdownMenuItem(
                value: p.id,
                child: Text(
                  '${p.name} [${p.protocolId.toUpperCase()}]',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: ctrl.updateBaseDefaultPrinter,
        ),
        const SizedBox(height: 10),
        TextFormField(
          key: ValueKey('mw_${media.widthUm}'),
          initialValue: DotConverter.umToMm(media.widthUm).toStringAsFixed(1),
          decoration: const InputDecoration(
            labelText: 'Etiket Genişliği (mm)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onFieldSubmitted: (v) {
            final mm = double.tryParse(v.replaceAll(',', '.'));
            if (mm != null && mm > 5) {
              ctrl.updateMediaSpec(
                media.copyWith(widthUm: DotConverter.mmToUm(mm)),
              );
            }
          },
        ),
        const SizedBox(height: 10),
        TextFormField(
          key: ValueKey('mh_${media.heightUm}'),
          initialValue: DotConverter.umToMm(media.heightUm).toStringAsFixed(1),
          decoration: const InputDecoration(
            labelText: 'Etiket Yüksekliği (mm)',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onFieldSubmitted: (v) {
            final mm = double.tryParse(v.replaceAll(',', '.'));
            if (mm != null && mm > 5) {
              ctrl.updateMediaSpec(
                media.copyWith(heightUm: DotConverter.mmToUm(mm)),
              );
            }
          },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<MediaSensorType>(
          key: ValueKey('ms_${media.sensorType.name}'),
          initialValue: media.sensorType,
          decoration: const InputDecoration(
            labelText: 'Sensör Türü',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: MediaSensorType.gap,
              child: Text('Aralıklı (Gap)'),
            ),
            DropdownMenuItem(
              value: MediaSensorType.blackMark,
              child: Text('Siyah İşaret (Black Mark)'),
            ),
            DropdownMenuItem(
              value: MediaSensorType.continuous,
              child: Text('Sürekli Rulo'),
            ),
          ],
          onChanged: (s) {
            if (s != null) ctrl.updateMediaSpec(media.copyWith(sensorType: s));
          },
        ),
        const Divider(height: 28),
        _AllTemplateVariablesSection(state: state, ctrl: ctrl),
        AllTemplateCountersSection(state: state, ctrl: ctrl),
      ],
    );
  }
}

/// TextField that commits both on Enter (`onSubmitted`) AND when focus leaves.
class _CommitOnBlurTextField extends StatefulWidget {
  const _CommitOnBlurTextField({
    required this.fieldKey,
    required this.initialValue,
    required this.decoration,
    required this.onCommit,
    this.maxLines = 1,
    this.keyboardType,
  });

  final Key fieldKey;
  final String initialValue;
  final InputDecoration decoration;
  final ValueChanged<String> onCommit;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  State<_CommitOnBlurTextField> createState() => _CommitOnBlurTextFieldState();
}

class _CommitOnBlurTextFieldState extends State<_CommitOnBlurTextField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _focusNode = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant _CommitOnBlurTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fieldKey != widget.fieldKey && !_focusNode.hasFocus) {
      _controller.text = widget.initialValue;
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _controller.text != widget.initialValue) {
      widget.onCommit(_controller.text);
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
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
      decoration: widget.decoration,
      onSubmitted: widget.onCommit,
    );
  }
}

/// Shows editable default values for any `{{variable}}` tokens inside [element].
class _ElementVariableDefaultsSection extends StatelessWidget {
  const _ElementVariableDefaultsSection({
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
    final keys = _varEngine.extractFieldKeys([element]).toList()..sort();
    if (keys.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 22),
        Row(
          children: [
            const Icon(Icons.data_object, size: 15, color: Color(0xFF38BDF8)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Değişken Öntanımlı Değerleri',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Varyasyon/yazdırma verisi boşsa bu değerler kullanılır (satır içi {{alan|değer}} de desteklenir).',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 8),
        for (final key in keys) _buildVariableField(key),
      ],
    );
  }

  Widget _buildVariableField(String key) {
    final baseVal = state.baseTemplate.defaultFieldValues[key] ?? '';
    final isVariant = state.isEditingVariant;
    final varVal = state.activeVariant?.fieldValues[key] ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _CommitOnBlurTextField(
        fieldKey: ValueKey(
          'vdef_${isVariant ? 'var' : 'base'}_${key}_${isVariant ? varVal : baseVal}',
        ),
        initialValue: isVariant ? varVal : baseVal,
        decoration: InputDecoration(
          labelText: isVariant
              ? '{{$key}} — Varyasyon Değeri'
              : '{{$key}} — Öntanımlı Değer',
          hintText: isVariant && baseVal.isNotEmpty
              ? 'Base varsayılan: $baseVal'
              : 'Örn: Örnek değer',
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        onCommit: (val) {
          if (isVariant) {
            ctrl.updateVariantFieldValue(key, val);
          } else {
            ctrl.updateDefaultFieldValue(key, val);
          }
        },
      ),
    );
  }
}

/// Lists all discovered variables across the entire Base template in Media Inspector.
class _AllTemplateVariablesSection extends StatelessWidget {
  const _AllTemplateVariablesSection({
    required this.state,
    required this.ctrl,
  });

  final DesignerState state;
  final DesignerController ctrl;

  static const _varEngine = VariableEngine();

  @override
  Widget build(BuildContext context) {
    final discovered = _varEngine.extractFieldKeys(
      state.baseTemplate.elements.values,
    );
    final allKeys = <String>{
      ...discovered,
      ...state.baseTemplate.defaultFieldValues.keys,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.data_object, size: 16, color: Color(0xFF38BDF8)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Şablon Değişkenleri (${allKeys.length})',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Metin, barkod veya tablo hücrelerindeki {{değişken}} alanlarına '
          'öntanımlı değer atayabilirsiniz.',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 10),
        if (allKeys.isEmpty)
          const Text(
            'Şablonda henüz {{değişken}} kullanılmıyor.',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          )
        else
          for (final key in allKeys)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CommitOnBlurTextField(
                fieldKey: ValueKey(
                  'all_vdef_${key}_${state.baseTemplate.defaultFieldValues[key] ?? ''}',
                ),
                initialValue:
                    state.baseTemplate.defaultFieldValues[key] ?? '',
                decoration: InputDecoration(
                  labelText: '${variableDisplayLabel(key)} (Öntanımlı)',
                  hintText: 'Varsayılan değer girin',
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onCommit: (val) => ctrl.updateDefaultFieldValue(key, val),
              ),
            ),
      ],
    );
  }
}

/// Dynamic Product Data Inspector displayed in Product (Variant) mode.
///
/// Automatically lists every `{{variable}}` discovered in the linked Base
/// Template (`product_name`, `gtin`, `skt`, `lot`, `sku`, or any custom field),
/// updates the canvas preview live, and exposes Base promotion/reset controls.
class _ProductDataInspector extends StatelessWidget {
  const _ProductDataInspector({
    required this.state,
    required this.ctrl,
    required this.printers,
    required this.onPromoteToBase,
  });

  final DesignerState state;
  final DesignerController ctrl;
  final List<PrinterProfile> printers;
  final VoidCallback? onPromoteToBase;

  @override
  Widget build(BuildContext context) {
    final variant = state.activeVariant!;
    final base = state.baseTemplate;
    final keys = extractTemplateVariableKeys(base, variant: variant);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 18,
              color: Color(0xFF10B981),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Ürün Verileri',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "Yerleşim '${base.name}' Base şablonundan miras alınır.",
          style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        if (variant.hasLayoutOverrides) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF59E0B)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Bu üründe Base'den farklı yerleşim değişiklikleri var",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: onPromoteToBase,
                      icon: const Icon(Icons.publish, size: 15),
                      label: const Text(
                        "Base Şablona Kaydet",
                        style: TextStyle(fontSize: 11),
                      ),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: ctrl.resetAllVariantLayoutOverrides,
                      icon: const Icon(Icons.restart_alt, size: 15),
                      label: const Text(
                        "Base'e Sıfırla",
                        style: TextStyle(fontSize: 11),
                      ),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _CommitOnBlurTextField(
          fieldKey: ValueKey('vmeta_name_${variant.id}_${variant.name}'),
          initialValue: variant.name,
          decoration: const InputDecoration(
            labelText: 'Ürün Adı',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onCommit: (val) {
            if (val.trim().isNotEmpty) {
              ctrl.updateVariantMetadata(name: val.trim());
            }
          },
        ),
        if (printers.isNotEmpty) ...[
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            key: ValueKey(
              'vmeta_pr_${variant.id}_${variant.defaultPrinterIdOverride}',
            ),
            initialValue: variant.defaultPrinterIdOverride,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Ürüne Özel Yazıcı',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text(
                  'Base Şablon Varsayılanı',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final p in printers)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => ctrl.updateVariantMetadata(
              defaultPrinterIdOverride: v,
              clearPrinterOverride: v == null,
            ),
          ),
        ],
        const Divider(height: 24),
        Row(
          children: [
            const Icon(Icons.data_object, size: 16, color: Color(0xFF10B981)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Etiket Değişkenleri (${keys.length})',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Base şablondaki tüm {{değişken}} alanları burada otomatik listelenir. '
          'Değişiklikler tuvalde anlık güncellenir.',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 10),
        if (keys.isEmpty)
          const Text(
            'Bağlı Base şablonda henüz {{değişken}} kullanılmıyor.',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          )
        else
          for (final key in keys)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CommitOnBlurTextField(
                fieldKey: ValueKey(
                  'vfield_${variant.id}_${key}_${variant.fieldValues[key] ?? ''}',
                ),
                initialValue: variant.fieldValues[key] ?? '',
                decoration: InputDecoration(
                  labelText: variableDisplayLabel(key),
                  hintText: (base.defaultFieldValues[key] ?? '').isNotEmpty
                      ? 'Base varsayılan: ${base.defaultFieldValues[key]}'
                      : 'Bu ürüne özel değer girin',
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onCommit: (val) => ctrl.updateVariantFieldValue(key, val),
              ),
            ),
      ],
    );
  }
}
