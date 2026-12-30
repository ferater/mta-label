/// Right Property Inspector pane (single element, multi-select anchor summary,
/// Base media, & Label variable data) with live keystroke updates and
/// touch-friendly stepper / font-size / segmented-tab controls.
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../core/widgets/print_orientation_selector.dart';
import '../../core/widgets/touch_inputs.dart';
import '../products/products_screen.dart';
import '../templates/history_fields_picker.dart';
import 'canvas_geometry.dart';
import 'computed_fields_section.dart';
import 'counter_inspector_section.dart';
import 'designer_controller.dart';
import 'designer_palette_layers_pane.dart';
import 'table_inspector_section.dart';
import 'token_insert_helper.dart';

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
      return _buildMultiSelectInspector(context, selCount);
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
              child: LiveTextField(
                fieldKey: ValueKey('el_name_${el.id}'),
                initialValue: el.name,
                style: Theme.of(context).textTheme.titleSmall,
                decoration: const InputDecoration(
                  labelText: 'Katman Adı',
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) => ctrl.renameElement(
                  el.id,
                  val,
                  coalesceKey: 'el:${el.id}:name',
                ),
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
        const SizedBox(height: 10),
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
        _mmStepper(el.id, ElementPropertyKeys.xUm, 'X (mm)', el.xUm),
        _mmStepper(el.id, ElementPropertyKeys.yUm, 'Y (mm)', el.yUm),
        _mmStepper(
          el.id,
          ElementPropertyKeys.widthUm,
          'Genişlik (mm)',
          el.widthUm,
          minMm: 2.0,
        ),
        _mmStepper(
          el.id,
          ElementPropertyKeys.heightUm,
          'Yükseklik (mm)',
          el.heightUm,
          minMm: 1.0,
        ),
        const SizedBox(height: 6),
        if (el is BarcodeElement)
          TouchSegmentedTabs<int>(
            label: 'Döndürme (Barkod)',
            subtitle: 'Barkodlar tarayıcı uyumluluğu için 90° adımlı döner.',
            value: el.rotation.degrees,
            isOverridden: _isOverridden(el.id, ElementPropertyKeys.rotation),
            onResetToBase: _resetCallback(el.id, ElementPropertyKeys.rotation),
            options: const [
              TouchTabOption(value: 0, label: '0°'),
              TouchTabOption(value: 90, label: '90°'),
              TouchTabOption(value: 180, label: '180°'),
              TouchTabOption(value: 270, label: '270°'),
            ],
            onChanged: (deg) => ctrl.updateElementProperties(
              el.id,
              {ElementPropertyKeys.rotation: deg.toDouble()},
              description: 'Ögeyi döndür ($deg°)',
            ),
          )
        else
          TouchNumberStepper(
            fieldKey: ValueKey('rot_free_${el.id}'),
            label: 'Döndürme Açısı (0°–359°)',
            value: el.rotationDegrees,
            step: 1,
            min: 0,
            max: 360,
            wrap: true,
            decimals: 0,
            unit: '°',
            isOverridden: _isOverridden(el.id, ElementPropertyKeys.rotation),
            onResetToBase: _resetCallback(el.id, ElementPropertyKeys.rotation),
            helperText:
                'Tuval üstündeki döndürme tutamacını sürükleyebilirsiniz (Shift: 15°).',
            presets: const [
              TouchNumberPreset(0, '0°'),
              TouchNumberPreset(90, '90°'),
              TouchNumberPreset(180, '180°'),
              TouchNumberPreset(270, '270°'),
            ],
            onChanged: (deg) {
              final norm = LabelRotation.normalizeDegrees(deg);
              ctrl.updateElementProperties(
                el.id,
                {ElementPropertyKeys.rotation: norm},
                description: 'Ögeyi döndür (${norm.round()}°)',
                coalesceKey: 'el:${el.id}:rot',
              );
            },
          ),
        const Divider(height: 24),
        if (el is TextElement) ..._buildTextFields(el),
        if (el is BarcodeElement) ..._buildBarcodeFields(el),
        if (el is ShapeElement) ..._buildShapeFields(el),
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

  Widget _buildMultiSelectInspector(BuildContext context, int selCount) {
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

  List<Widget> _buildTextFields(TextElement el) => [
    LiveTextField(
      fieldKey: ValueKey('txt_${el.id}'),
      initialValue: el.text,
      maxLines: 3,
      decoration: _propDecoration(
        el.id,
        ElementPropertyKeys.text,
        'Metin / Değişken ({{alan}} veya {{alan|varsayılan}})',
      ),
      onChanged: (val) => ctrl.updateElementProperties(
        el.id,
        {ElementPropertyKeys.text: val},
        description: 'Metni düzenle',
        coalesceKey: 'el:${el.id}:text',
      ),
    ),
    const SizedBox(height: 8),
    TokenInsertBar(
      state: state,
      ctrl: ctrl,
      onInsertToken: (token) {
        final next = el.text.isEmpty ? token : '${el.text}$token';
        ctrl.updateElementProperties(
          el.id,
          {ElementPropertyKeys.text: next},
          description: 'Metne alan ekle',
        );
      },
    ),
    const SizedBox(height: 12),
    TouchFontSizeField(
      fieldKey: ValueKey('fs_${el.id}'),
      label: 'Yazı Boyutu (pt)',
      valuePt: el.fontSizePt,
      isOverridden: _isOverridden(el.id, ElementPropertyKeys.fontSizePt),
      onResetToBase: _resetCallback(el.id, ElementPropertyKeys.fontSizePt),
      onChanged: (pt) => ctrl.updateElementProperties(
        el.id,
        {ElementPropertyKeys.fontSizePt: pt},
        description: 'Yazı boyutunu değiştir',
        coalesceKey: 'el:${el.id}:fs',
      ),
    ),
    const SizedBox(height: 12),
    TouchBoolTabs(
      label: 'Kalın (Bold)',
      value: el.bold,
      falseLabel: 'Normal',
      trueLabel: 'Kalın',
      trueIcon: Icons.format_bold,
      boldTrueLabel: true,
      isOverridden: _isOverridden(el.id, ElementPropertyKeys.bold),
      onResetToBase: _resetCallback(el.id, ElementPropertyKeys.bold),
      onChanged: (v) => ctrl.updateElementProperties(
        el.id,
        {ElementPropertyKeys.bold: v},
        description: v ? 'Kalın yap' : 'Normal yap',
      ),
    ),
    const SizedBox(height: 10),
    TouchBoolTabs(
      label: 'Ters Renk (Siyah Zemin)',
      value: el.invertColors,
      falseLabel: 'Normal',
      trueLabel: 'Siyah Zemin',
      trueIcon: Icons.invert_colors,
      isOverridden: _isOverridden(el.id, ElementPropertyKeys.invertColors),
      onResetToBase: _resetCallback(el.id, ElementPropertyKeys.invertColors),
      onChanged: (v) => ctrl.updateElementProperties(
        el.id,
        {ElementPropertyKeys.invertColors: v},
        description: 'Ters renk değiştir',
      ),
    ),
    const SizedBox(height: 10),
    TouchSegmentedTabs<TextAlignment>(
      label: 'Metin Hizalama',
      value: el.alignment,
      isOverridden: _isOverridden(el.id, ElementPropertyKeys.alignment),
      onResetToBase: _resetCallback(el.id, ElementPropertyKeys.alignment),
      options: const [
        TouchTabOption(
          value: TextAlignment.left,
          label: 'Sol',
          icon: Icons.format_align_left,
        ),
        TouchTabOption(
          value: TextAlignment.center,
          label: 'Orta',
          icon: Icons.format_align_center,
        ),
        TouchTabOption(
          value: TextAlignment.right,
          label: 'Sağ',
          icon: Icons.format_align_right,
        ),
      ],
      onChanged: (align) => ctrl.updateElementProperties(
        el.id,
        {ElementPropertyKeys.alignment: align.name},
        description: 'Metin hizalamasını değiştir',
      ),
    ),
    _ElementVariableDefaultsSection(element: el, state: state, ctrl: ctrl),
  ];

  List<Widget> _buildBarcodeFields(BarcodeElement el) => [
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
    LiveTextField(
      fieldKey: ValueKey('bdata_${el.id}'),
      initialValue: el.data,
      decoration: _propDecoration(
        el.id,
        ElementPropertyKeys.data,
        'Barkod Verisi / GS1 AI',
      ),
      onChanged: (val) => ctrl.updateElementProperties(
        el.id,
        {ElementPropertyKeys.data: val},
        description: 'Barkod verisini düzenle',
        coalesceKey: 'el:${el.id}:bdata',
      ),
    ),
    const SizedBox(height: 8),
    TokenInsertBar(
      state: state,
      ctrl: ctrl,
      onInsertToken: (token) {
        final next = el.data.isEmpty ? token : '${el.data}$token';
        ctrl.updateElementProperties(
          el.id,
          {ElementPropertyKeys.data: next},
          description: 'Barkoda alan ekle',
        );
      },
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
    else ...[
      TouchIntStepper(
        fieldKey: ValueKey('bmod_${el.id}'),
        label: 'Çubuk / Modül Kalınlığı (dot)',
        value: el.moduleWidthDots,
        min: 1,
        max: 12,
        unit: 'dot',
        isOverridden: _isOverridden(el.id, ElementPropertyKeys.moduleWidthDots),
        onResetToBase: _resetCallback(
          el.id,
          ElementPropertyKeys.moduleWidthDots,
        ),
        onChanged: (dots) => ctrl.updateElementProperties(
          el.id,
          {ElementPropertyKeys.moduleWidthDots: dots},
          description: 'Çubuk kalınlığını değiştir',
          coalesceKey: 'el:${el.id}:bmod',
        ),
      ),
      const SizedBox(height: 10),
      TouchBoolTabs(
        label: 'Altında Yazı (HRI)',
        value: el.showHumanReadable,
        falseLabel: 'Gizli',
        trueLabel: 'Göster',
        isOverridden: _isOverridden(
          el.id,
          ElementPropertyKeys.showHumanReadable,
        ),
        onResetToBase: _resetCallback(
          el.id,
          ElementPropertyKeys.showHumanReadable,
        ),
        onChanged: (v) => ctrl.updateElementProperties(el.id, {
          ElementPropertyKeys.showHumanReadable: v,
        }),
      ),
      if (el.showHumanReadable) ...[
        const SizedBox(height: 10),
        TouchFontSizeField(
          fieldKey: ValueKey('bhri_pt_${el.id}'),
          label: 'Alt Yazı Boyutu (pt)',
          valuePt: el.humanReadableFontSizePt ?? 8.0,
          minPt: 4.0,
          maxPt: 48.0,
          isOverridden: _isOverridden(
            el.id,
            ElementPropertyKeys.humanReadableFontSizePt,
          ),
          onResetToBase: _resetCallback(
            el.id,
            ElementPropertyKeys.humanReadableFontSizePt,
          ),
          onChanged: (pt) => ctrl.updateElementProperties(
            el.id,
            {ElementPropertyKeys.humanReadableFontSizePt: pt},
            description: 'Barkod alt yazı boyutunu değiştir',
            coalesceKey: 'el:${el.id}:bhri_pt',
          ),
        ),
        const SizedBox(height: 10),
        TouchBoolTabs(
          label: 'Alt Yazı Kalın (Bold)',
          value: el.humanReadableBold,
          falseLabel: 'Normal',
          trueLabel: 'Kalın',
          trueIcon: Icons.format_bold,
          boldTrueLabel: true,
          isOverridden: _isOverridden(
            el.id,
            ElementPropertyKeys.humanReadableBold,
          ),
          onResetToBase: _resetCallback(
            el.id,
            ElementPropertyKeys.humanReadableBold,
          ),
          onChanged: (v) => ctrl.updateElementProperties(el.id, {
            ElementPropertyKeys.humanReadableBold: v,
          }),
        ),
        const SizedBox(height: 10),
        TouchSegmentedTabs<TextAlignment>(
          label: 'Alt Yazı Hizalama',
          value: el.humanReadableAlignment,
          isOverridden: _isOverridden(
            el.id,
            ElementPropertyKeys.humanReadableAlignment,
          ),
          onResetToBase: _resetCallback(
            el.id,
            ElementPropertyKeys.humanReadableAlignment,
          ),
          options: const [
            TouchTabOption(
              value: TextAlignment.left,
              label: 'Sol',
              icon: Icons.format_align_left,
            ),
            TouchTabOption(
              value: TextAlignment.center,
              label: 'Orta',
              icon: Icons.format_align_center,
            ),
            TouchTabOption(
              value: TextAlignment.right,
              label: 'Sağ',
              icon: Icons.format_align_right,
            ),
          ],
          onChanged: (align) => ctrl.updateElementProperties(el.id, {
            ElementPropertyKeys.humanReadableAlignment: align.name,
          }),
        ),
      ],
    ],
    _ElementVariableDefaultsSection(element: el, state: state, ctrl: ctrl),
  ];

  List<Widget> _buildShapeFields(ShapeElement el) => [
    _mmStepper(
      el.id,
      ElementPropertyKeys.strokeWidthUm,
      'Çizgi Kalınlığı (mm)',
      el.strokeWidthUm,
      stepMm: 0.1,
      minMm: 0.1,
      maxMm: 20.0,
    ),
    if (el.shapeKind != ShapeKind.line) ...[
      const SizedBox(height: 4),
      TouchBoolTabs(
        label: 'Şekil Dolgusu',
        subtitle: 'Çerçeve modunda yalnızca kenarlıktan seçilir',
        value: el.filled,
        falseLabel: 'Çerçeve',
        trueLabel: 'İçi Dolu',
        isOverridden: _isOverridden(el.id, ElementPropertyKeys.filled),
        onResetToBase: _resetCallback(el.id, ElementPropertyKeys.filled),
        onChanged: (v) => ctrl.updateElementProperties(el.id, {
          ElementPropertyKeys.filled: v,
        }),
      ),
    ],
  ];

  Widget _mmStepper(
    String elementId,
    String propKey,
    String label,
    int currentUm, {
    double stepMm = 1.0,
    double? minMm,
    double? maxMm,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TouchNumberStepper(
        fieldKey: ValueKey('${elementId}_$propKey'),
        label: label,
        value: DotConverter.umToMm(currentUm),
        step: stepMm,
        min: minMm,
        max: maxMm,
        decimals: 1,
        unit: 'mm',
        isOverridden: _isOverridden(elementId, propKey),
        onResetToBase: _resetCallback(elementId, propKey),
        onChanged: (mm) => ctrl.updateElementProperties(
          elementId,
          {propKey: DotConverter.mmToUm(mm)},
          description: '$label değiştir',
          coalesceKey: 'el:$elementId:$propKey',
        ),
      ),
    );
  }

  bool _isOverridden(String elementId, String propKey) =>
      state.isEditingVariant &&
      state.effective.isPropertyOverridden(elementId, propKey);

  VoidCallback? _resetCallback(String elementId, String propKey) =>
      _isOverridden(elementId, propKey)
      ? () => ctrl.resetPropertyToBase(elementId, propKey)
      : null;

  InputDecoration _propDecoration(
    String elementId,
    String propKey,
    String label,
  ) {
    final overridden = _isOverridden(elementId, propKey);
    return InputDecoration(
      labelText: overridden ? "$label • Base'den farklı" : label,
      isDense: true,
      border: const OutlineInputBorder(),
      suffixIcon: overridden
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
        TouchNumberStepper(
          fieldKey: ValueKey('mw_${state.baseTemplate.id}'),
          label: 'Etiket Genişliği (mm)',
          value: DotConverter.umToMm(media.widthUm),
          step: 1.0,
          min: 10.0,
          max: 300.0,
          decimals: 1,
          unit: 'mm',
          onChanged: (mm) => ctrl.updateMediaSpec(
            media.copyWith(widthUm: DotConverter.mmToUm(mm)),
            coalesceKey: 'media:w',
          ),
        ),
        const SizedBox(height: 10),
        TouchNumberStepper(
          fieldKey: ValueKey('mh_${state.baseTemplate.id}'),
          label: 'Etiket Yüksekliği (mm)',
          value: DotConverter.umToMm(media.heightUm),
          step: 1.0,
          min: 10.0,
          max: 300.0,
          decimals: 1,
          unit: 'mm',
          onChanged: (mm) => ctrl.updateMediaSpec(
            media.copyWith(heightUm: DotConverter.mmToUm(mm)),
            coalesceKey: 'media:h',
          ),
        ),
        const SizedBox(height: 12),
        PrintOrientationSelector(
          label: 'Yerleşim (Baskı Yönü)',
          value: media.printOrientation,
          media: media,
          onChanged: (rot) =>
              ctrl.updateMediaSpec(media.copyWith(printOrientation: rot)),
        ),
        const SizedBox(height: 12),
        TouchSegmentedTabs<MediaSensorType>(
          label: 'Sensör Türü',
          value: media.sensorType,
          options: const [
            TouchTabOption(value: MediaSensorType.gap, label: 'Gap'),
            TouchTabOption(
              value: MediaSensorType.blackMark,
              label: 'Siyah İşaret',
            ),
            TouchTabOption(
              value: MediaSensorType.continuous,
              label: 'Sürekli',
            ),
          ],
          onChanged: (s) => ctrl.updateMediaSpec(media.copyWith(sensorType: s)),
        ),
        const Divider(height: 28),
        HistoryFieldsPickerSection(
          base: state.baseTemplate,
          selectedFields: state.baseTemplate.historyVisibleFields,
          onChanged: ctrl.updateHistoryVisibleFields,
        ),
        const Divider(height: 28),
        _AllTemplateVariablesSection(state: state, ctrl: ctrl),
        ComputedFieldsInspectorSection(state: state, ctrl: ctrl),
        AllTemplateCountersSection(state: state, ctrl: ctrl),
      ],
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
    final keys = _varEngine
        .extractFieldKeys(
          [element],
          computedFields: state.baseTemplate.computedFields,
        )
        .toList()
      ..sort();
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
          'Etiket/yazdırma verisi boşsa bu değerler kullanılır (satır içi {{alan|değer}} de desteklenir).',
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
      child: LiveTextField(
        fieldKey: ValueKey(
          'vdef_${isVariant ? state.activeVariant!.id : state.baseTemplate.id}_$key',
        ),
        initialValue: isVariant ? varVal : baseVal,
        decoration: InputDecoration(
          labelText: isVariant
              ? '{{$key}} — Etiket Değeri'
              : '{{$key}} — Öntanımlı Değer',
          hintText: isVariant && baseVal.isNotEmpty
              ? 'Base varsayılan: $baseVal'
              : 'Örn: Örnek değer',
          isDense: true,
          border: const OutlineInputBorder(),
        ),
        onChanged: (val) {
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
      computedFields: state.baseTemplate.computedFields,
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
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Draggable<CanvasDropPayload>(
                    data: FieldTokenDropPayload(
                      name: key,
                      textTemplate: '{{$key}}',
                    ),
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    feedback: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xFF10B981).withValues(alpha: 0.94),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.data_object,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '{{$key}}',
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
                    child: const Tooltip(
                      message: 'Değişkeni tuvale sürükleyip bırakın',
                      child: Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.drag_indicator,
                          size: 18,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: LiveTextField(
                      fieldKey: ValueKey(
                        'all_vdef_${state.baseTemplate.id}_$key',
                      ),
                      initialValue:
                          state.baseTemplate.defaultFieldValues[key] ?? '',
                      decoration: InputDecoration(
                        labelText: '${variableDisplayLabel(key)} (Öntanımlı)',
                        hintText: 'Varsayılan değer girin',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (val) => ctrl.updateDefaultFieldValue(key, val),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Dynamic Label Data Inspector displayed in Label (Variant) mode.
///
/// Every `{{variable}}` field updates the canvas live on each keystroke.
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
    const varEngine = VariableEngine();
    final previewFields = <String, String>{
      ...base.defaultFieldValues,
      ...variant.fieldValues,
    };
    final previewCounters = <String, String>{
      for (final e in base.counterDefaults.entries)
        e.key: e.value.formatValue(e.value.startValue),
    };

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            const Icon(
              Icons.label_outlined,
              size: 18,
              color: Color(0xFF10B981),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Etiket Verileri',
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
                  "Bu etikette Base'den farklı yerleşim değişiklikleri var",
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
                        'Base Şablona Kaydet',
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
        LiveTextField(
          fieldKey: ValueKey('vmeta_name_${variant.id}'),
          initialValue: variant.name,
          decoration: const InputDecoration(
            labelText: 'Etiket Adı',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onChanged: (val) {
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
              labelText: 'Etikete Özel Yazıcı',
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
          'Yazdığınız anda tuvalde canlı güncellenir.',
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
              child: LiveTextField(
                fieldKey: ValueKey('vfield_${variant.id}_$key'),
                initialValue: variant.fieldValues[key] ?? '',
                decoration: InputDecoration(
                  labelText: base.computedFields.containsKey(key)
                      ? '${variableDisplayLabel(key)} (Otomatik)'
                      : variableDisplayLabel(key),
                  hintText: base.computedFields.containsKey(key)
                      ? 'Otomatik: ${varEngine.evaluateComputedField(base.computedFields[key]!, fields: previewFields, counterValues: previewCounters)}'
                      : ((base.defaultFieldValues[key] ?? '').isNotEmpty
                            ? 'Base varsayılan: ${base.defaultFieldValues[key]}'
                            : 'Bu etikete özel değer girin'),
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (val) => ctrl.updateVariantFieldValue(key, val),
              ),
            ),
      ],
    );
  }
}
