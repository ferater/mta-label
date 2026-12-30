/// Left palette (click AND drag-and-drop) + drag-reorderable Layers pane.
///
/// In Product (Variant) mode when layout is locked to Base, displays a clean
/// Product & Linked Base navigator instead of the Base element palette so users
/// never confuse Product data editing with Base template layout design.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'designer_controller.dart';

/// Unified drag-and-drop payload accepted by the 2D label canvas [DragTarget].
sealed class CanvasDropPayload {
  const CanvasDropPayload();
}

/// Drops a brand-new element from the left palette (`ÖGE EKLE`) at cursor.
final class PaletteDropPayload extends CanvasDropPayload {
  const PaletteDropPayload(this.kind);
  final PaletteItemKind kind;
}

/// Drags an existing layer from `KATMANLAR` directly onto the canvas to
/// reposition (and unhide if hidden) at the drop coordinate.
final class LayerMoveDropPayload extends CanvasDropPayload {
  const LayerMoveDropPayload(this.elementId);
  final String elementId;
}

/// Drops a right-side Computed Field, Counter, or Variable onto the canvas as
/// a new `TextElement` bound to [textTemplate] right at the drop coordinate.
final class FieldTokenDropPayload extends CanvasDropPayload {
  const FieldTokenDropPayload({
    required this.name,
    required this.textTemplate,
    this.widthUm = 40000,
    this.heightUm = 8000,
  });

  final String name;
  final String textTemplate;
  final int widthUm;
  final int heightUm;
}

/// Draggable and clickable element kinds in the left Designer palette.
enum PaletteItemKind {
  text('Metin', Icons.title, 40000, 8000),
  image('Logo / Görsel', Icons.image_outlined, 24000, 24000),
  gs1128('GS1-128', Icons.barcode_reader, 64000, 18000),
  qrCode('QR Kod', Icons.qr_code_2, 18000, 18000),
  dataMatrix('DataMatrix', Icons.grid_on, 16000, 16000),
  rectangle('Kutu', Icons.crop_square, 30000, 15000),
  line('Çizgi', Icons.horizontal_rule, 60000, 500),
  table('Tablo', Icons.table_chart_outlined, 56000, 16000);

  const PaletteItemKind(
    this.label,
    this.icon,
    this.defaultWidthUm,
    this.defaultHeightUm,
  );

  final String label;
  final IconData icon;
  final int defaultWidthUm;
  final int defaultHeightUm;
}

/// Pure factory constructing a new [LabelElement] for any non-image [PaletteItemKind]
/// placed at `(xUm, yUm)`.
LabelElement createPaletteElement({
  required PaletteItemKind kind,
  required String id,
  required int xUm,
  required int yUm,
}) {
  return switch (kind) {
    PaletteItemKind.text => TextElement(
      id: id,
      name: 'Metin',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      text: 'Yeni Metin',
    ),
    PaletteItemKind.image => ImageElement(
      id: id,
      name: 'Logo',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
    ),
    PaletteItemKind.gs1128 => BarcodeElement(
      id: id,
      name: 'GS1-128',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      symbology: BarcodeSymbology.gs1128,
      data: '(01)08690000000012(21){{counter:serial}}',
    ),
    PaletteItemKind.qrCode => BarcodeElement(
      id: id,
      name: 'QR Kod',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      symbology: BarcodeSymbology.qrCode,
      data: 'https://mta.example',
      showHumanReadable: false,
      moduleWidthDots: 4,
    ),
    PaletteItemKind.dataMatrix => BarcodeElement(
      id: id,
      name: 'DataMatrix',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      symbology: BarcodeSymbology.dataMatrix,
      data: 'DM-001',
      showHumanReadable: false,
      moduleWidthDots: 5,
    ),
    PaletteItemKind.rectangle => ShapeElement(
      id: id,
      name: 'Kutu',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      shapeKind: ShapeKind.rectangle,
    ),
    PaletteItemKind.line => ShapeElement(
      id: id,
      name: 'Çizgi',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      shapeKind: ShapeKind.line,
      strokeWidthUm: 500,
    ),
    PaletteItemKind.table => TableElement(
      id: id,
      name: 'Tablo',
      xUm: xUm,
      yUm: yUm,
      widthUm: kind.defaultWidthUm,
      heightUm: kind.defaultHeightUm,
      rows: 2,
      columns: 2,
      cellData: const [
        ['Alan', 'Değer'],
        ['Lot', '{{lot}}'],
      ],
    ),
  };
}

/// Left studio pane: draggable + clickable element palette & drag-reorderable Layers list.
class DesignerPaletteLayersPane extends StatelessWidget {
  const DesignerPaletteLayersPane({
    super.key,
    required this.state,
    required this.ctrl,
    required this.onTapAddItem,
    this.onSwitchToBase,
  });

  final DesignerState state;
  final DesignerController ctrl;
  final ValueChanged<PaletteItemKind> onTapAddItem;
  final VoidCallback? onSwitchToBase;

  @override
  Widget build(BuildContext context) {
    final layers = state.layersTopFirst;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isEditingVariant) ...[
          _ProductModeSidebarHeader(
            state: state,
            onSwitchToBase: onSwitchToBase,
          ),
          const Divider(height: 14),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'ÖGE EKLE',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              Text(
                'Tıkla veya Sürükle',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final kind in PaletteItemKind.values)
                _DraggablePaletteChip(
                  kind: kind,
                  onTap: () => onTapAddItem(kind),
                ),
            ],
          ),
        ),
        const Divider(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'KATMANLAR (${layers.length})',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              Flexible(
                child: Text(
                  'Sürükle / Sırala',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: layers.length,
            onReorderItem: ctrl.reorderLayerByTopFirstIndex,
            itemBuilder: (ctx, i) => _buildLayerRow(ctx, layers[i], i),
          ),
        ),
      ],
    );
  }

  Widget _buildLayerRow(
    BuildContext context,
    DesignerLayerEntry layer,
    int index,
  ) {
    final el = layer.element;
    final isSelected = state.selectedElementIds.contains(el.id);
    final isAnchor =
        state.selectedElementIds.length > 1 && el.id == state.anchorElementId;
    final isVisible = layer.isEffectivelyVisible;
    final subtleIconColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFCBD5E1)
        : const Color(0xFF475569);

    return Material(
      key: ValueKey('layer_${el.id}'),
      color: isAnchor
          ? const Color(0xFF10B981).withValues(alpha: 0.22)
          : (isSelected
                ? Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.45)
                : Colors.transparent),
      child: InkWell(
        onTap: isVisible
            ? () => ctrl.selectElement(
                el.id,
                additive: HardwareKeyboard.instance.isShiftPressed,
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Row(
            children: [
              if (layer.canReorder)
                ReorderableDragStartListener(
                  index: index,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Tooltip(
                        message: 'Sıralamak için sürükleyin',
                        child: Icon(
                          Icons.drag_indicator,
                          size: 16,
                          color: subtleIconColor.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Draggable<CanvasDropPayload>(
                  data: LayerMoveDropPayload(el.id),
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  feedback: Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.92),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_iconFor(el), size: 15, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            el.name,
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
                  childWhenDragging: Opacity(
                    opacity: 0.4,
                    child: Row(
                      children: [
                        Icon(
                          _iconFor(el),
                          size: 16,
                          color: isVisible ? null : Theme.of(context).hintColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            el.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isVisible
                                  ? null
                                  : Theme.of(context).hintColor,
                              decoration: isVisible
                                  ? null
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onDoubleTap: () => _showRenameLayerDialog(context, el),
                    child: Tooltip(
                      message:
                          'Tuvale sürükleyin • Yeniden adlandırmak için çift tıklayın',
                      waitDuration: const Duration(milliseconds: 600),
                      child: Row(
                        children: [
                          Icon(
                            _iconFor(el),
                            size: 16,
                            color: isVisible
                                ? null
                                : Theme.of(context).hintColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              el.name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isVisible
                                    ? null
                                    : Theme.of(context).hintColor,
                                decoration: isVisible
                                    ? null
                                    : TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isAnchor)
                const Padding(
                  padding: EdgeInsets.only(right: 3),
                  child: Tooltip(
                    message: 'Sabit Hizalama Referansı (Son Seçilen)',
                    child: Icon(
                      Icons.anchor,
                      size: 13,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ),
              if (el.promptAtPrint)
                const Padding(
                  padding: EdgeInsets.only(right: 3),
                  child: Tooltip(
                    message: 'Yazdırma ekranında değer istenir',
                    child: Icon(
                      Icons.edit_note,
                      size: 14,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                ),
              if (layer.isOverridden)
                const Padding(
                  padding: EdgeInsets.only(right: 2),
                  child: Tooltip(
                    message: "Base şablondan farklı (override)",
                    child: Icon(
                      Icons.fiber_manual_record,
                      size: 8,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
              _MiniIconBtn(
                tooltip: el.printable
                    ? 'Yazdırılıyor (Baskıdan çıkarmak için tıkla)'
                    : 'Yazdırılmıyor (Baskıya dahil etmek için tıkla)',
                icon: el.printable
                    ? Icons.print_outlined
                    : Icons.print_disabled_outlined,
                color: el.printable
                    ? subtleIconColor
                    : const Color(0xFFEF4444),
                onPressed: () => ctrl.toggleElementPrintable(el.id),
              ),
              _MiniIconBtn(
                tooltip: el.locked ? 'Kilidi Aç' : 'Kilitle',
                icon: el.locked ? Icons.lock : Icons.lock_open,
                color: el.locked ? const Color(0xFFF59E0B) : subtleIconColor,
                onPressed: () => ctrl.toggleElementLock(el.id),
              ),
              _MiniIconBtn(
                tooltip: isVisible ? 'Gizle' : 'Göster',
                icon: isVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: isVisible
                    ? subtleIconColor
                    : Theme.of(context).hintColor,
                onPressed: () => ctrl.toggleElementVisibility(el.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRenameLayerDialog(
    BuildContext context,
    LabelElement el,
  ) async {
    final nameCtrl = TextEditingController(text: el.name);
    final nextName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Katmanı Yeniden Adlandır'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Katman Adı',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (nextName != null && nextName.trim().isNotEmpty) {
      ctrl.renameElement(el.id, nextName.trim());
    }
  }

  IconData _iconFor(LabelElement el) => switch (el) {
    TextElement() => Icons.title,
    BarcodeElement() => Icons.qr_code,
    ShapeElement() => Icons.crop_square,
    ImageElement() => Icons.image_outlined,
    TableElement() => Icons.table_chart_outlined,
  };
}

class _ProductModeSidebarHeader extends StatelessWidget {
  const _ProductModeSidebarHeader({
    required this.state,
    this.onSwitchToBase,
  });

  final DesignerState state;
  final VoidCallback? onSwitchToBase;

  @override
  Widget build(BuildContext context) {
    final variant = state.activeVariant!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF10B981).withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 15,
                  color: Color(0xFF10B981),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    variant.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Şablon: ${state.baseTemplate.name}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onSwitchToBase,
              icon: const Icon(Icons.foundation, size: 14),
              label: const Text(
                'Base Şablonu Aç',
                style: TextStyle(fontSize: 11),
              ),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggablePaletteChip extends StatelessWidget {
  const _DraggablePaletteChip({required this.kind, required this.onTap});

  final PaletteItemKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final chip = ActionChip(
      avatar: Icon(kind.icon, size: 16),
      label: Text(kind.label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
    );

    return Draggable<CanvasDropPayload>(
      data: PaletteDropPayload(kind),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF0EA5E9).withValues(alpha: 0.92),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(kind.icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                kind.label,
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
      childWhenDragging: Opacity(opacity: 0.45, child: chip),
      child: chip,
    );
  }
}

class _MiniIconBtn extends StatelessWidget {
  const _MiniIconBtn({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    required this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 24,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 22, height: 24),
        visualDensity: VisualDensity.compact,
        iconSize: 15,
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 15,
          color: onPressed == null
              ? color.withValues(alpha: 0.28)
              : color,
        ),
      ),
    );
  }
}
