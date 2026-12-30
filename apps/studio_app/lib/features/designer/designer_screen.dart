/// Full 3-pane 2D Label Designer screen coordinating toolbar, drag-drop canvas,
/// keyboard shortcuts, right-click menu, Base/Variant promotion, and Quick Print.
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';
import '../../core/widgets/print_orientation_selector.dart';
import '../../core/widgets/touch_inputs.dart';
import '../print_center/print_prompt_panel.dart';
import '../products/products_screen.dart';
import 'canvas_geometry.dart';
import 'designer_controller.dart';
import 'designer_inspector_pane.dart';
import 'designer_palette_layers_pane.dart';
import 'label_canvas_widget.dart';

class DesignerScreen extends ConsumerStatefulWidget {
  const DesignerScreen({super.key});

  @override
  ConsumerState<DesignerScreen> createState() => _DesignerScreenState();
}

class _DesignerScreenState extends ConsumerState<DesignerScreen> {
  final FocusNode _canvasFocus = FocusNode(debugLabel: 'DesignerCanvasFocus');
  final GlobalKey _canvasKey = GlobalKey(debugLabel: 'DesignerCanvasBox');
  Size _canvasViewportSize = Size.zero;
  bool _initialAutoFitDone = false;
  String? _lastFittedDocKey;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      BrowserContextMenu.disableContextMenu();
    }
  }

  @override
  void dispose() {
    if (kIsWeb) {
      BrowserContextMenu.enableContextMenu();
    }
    _canvasFocus.dispose();
    super.dispose();
  }

  void _fitCanvasToViewport() {
    ref.read(designerProvider.notifier).fitToViewport(_canvasViewportSize);
  }

  bool _isTypingInTextField() {
    final primary = FocusManager.instance.primaryFocus;
    final ctx = primary?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final hw = HardwareKeyboard.instance;
    final isCtrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final isShift = hw.isShiftPressed;
    final key = event.logicalKey;
    final ctrl = ref.read(designerProvider.notifier);
    final state = ref.read(designerProvider);
    final clipboard = ref.read(elementClipboardProvider);

    if (isCtrlOrMeta && key == LogicalKeyboardKey.keyS) {
      _saveAndNotify();
      return KeyEventResult.handled;
    }

    if (_isTypingInTextField()) {
      return KeyEventResult.ignored;
    }

    if (isCtrlOrMeta) {
      if (key == LogicalKeyboardKey.keyZ) {
        if (isShift) {
          if (ctrl.canRedo) ctrl.redo();
        } else {
          if (ctrl.canUndo) ctrl.undo();
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyY) {
        if (ctrl.canRedo) ctrl.redo();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC) {
        final sel = state.selectedElement;
        if (sel != null) clipboard.copy(sel);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyV) {
        final existingNames = ref
            .read(designerProvider)
            .layersTopFirst
            .map((l) => l.element.name);
        final cloned = clipboard.cloneWithNewId(
          ctrl.nextElementId('el'),
          existingNames: existingNames,
        );
        if (cloned != null) ctrl.addElement(cloned);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyD) {
        ctrl.duplicateSelected();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyA) {
        ctrl.selectAllVisible();
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.escape) {
      ctrl.selectElement(null);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace) {
      if (state.selectedElementIds.isNotEmpty) {
        ctrl.deleteSelectedElements();
        return KeyEventResult.handled;
      }
    }

    if (state.selectedElementIds.isNotEmpty) {
      final stepUm = isShift
          ? 200
          : (state.snapGridUm > 0 ? state.snapGridUm : 1000);
      if (key == LogicalKeyboardKey.arrowLeft) {
        ctrl.nudgeSelected(-stepUm, 0);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        ctrl.nudgeSelected(stepUm, 0);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        ctrl.nudgeSelected(0, -stepUm);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        ctrl.nudgeSelected(0, stepUm);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(designerProvider);
    final ctrl = ref.read(designerProvider.notifier);
    final ws = ref.watch(workspaceProvider);
    final clipboard = ref.read(elementClipboardProvider);
    final selected = state.selectedElement;
    final selCount = state.selectedElementIds.length;

    return Focus(
      focusNode: _canvasFocus,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Full-width 3-zone Studio Header (Left picker | Center tools | Right actions)
          Container(
            width: double.infinity,
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: LayoutBuilder(
              builder: (ctx, headerConstraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: headerConstraints.maxWidth,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Left zone: Searchable Product Picker (no Base badge)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SearchableProductPickerButton(
                              allProducts: ws.variants,
                              baseTemplates: ws.baseTemplates,
                              activeVariantId: state.activeVariant?.id,
                              onSelectProduct: (v) => _switchToProduct(v),
                            ),
                            const SizedBox(width: 10),
                            _toolbarDivider(context),
                            _toolbarIcon(
                              tooltip: ctrl.undoLabel != null
                                  ? 'Geri Al (Ctrl+Z): ${ctrl.undoLabel}'
                                  : 'Geri Al (Ctrl+Z)',
                              icon: Icons.undo,
                              onPressed: ctrl.canUndo ? ctrl.undo : null,
                            ),
                            _toolbarIcon(
                              tooltip: ctrl.redoLabel != null
                                  ? 'Yinele (Ctrl+Y): ${ctrl.redoLabel}'
                                  : 'Yinele (Ctrl+Y)',
                              icon: Icons.redo,
                              onPressed: ctrl.canRedo ? ctrl.redo : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Kopyala (Ctrl+C)',
                              icon: Icons.copy,
                              size: 17,
                              onPressed: selected != null
                                  ? () => clipboard.copy(selected)
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Yapıştır (Ctrl+V)',
                              icon: Icons.paste,
                              size: 17,
                              onPressed: () {
                                final cloned = clipboard.cloneWithNewId(
                                  ctrl.nextElementId('el'),
                                  existingNames: state.layersTopFirst.map(
                                    (l) => l.element.name,
                                  ),
                                );
                                if (cloned != null) ctrl.addElement(cloned);
                              },
                            ),
                            _toolbarIcon(
                              tooltip: 'Çoğalt (Ctrl+D)',
                              icon: Icons.control_point_duplicate,
                              size: 18,
                              onPressed: selCount > 0
                                  ? ctrl.duplicateSelected
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: selCount > 1
                                  ? '$selCount ögeyi sil (Delete)'
                                  : 'Sil (Delete)',
                              icon: Icons.delete_outline,
                              onPressed: selCount > 0
                                  ? ctrl.deleteSelectedElements
                                  : null,
                            ),
                            _toolbarDivider(context),
                            _toolbarIcon(
                              tooltip: 'Sola Hizala (Son seçilen sabit)',
                              icon: Icons.align_horizontal_left,
                              size: 18,
                              onPressed: selCount > 0
                                  ? () =>
                                        ctrl.alignSelected(AlignmentAction.left)
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Yatay Ortala (Son seçilen sabit)',
                              icon: Icons.align_horizontal_center,
                              size: 18,
                              onPressed: selCount > 0
                                  ? () => ctrl.alignSelected(
                                        AlignmentAction.centerH,
                                      )
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Sağa Hizala (Son seçilen sabit)',
                              icon: Icons.align_horizontal_right,
                              size: 18,
                              onPressed: selCount > 0
                                  ? () => ctrl.alignSelected(
                                        AlignmentAction.right,
                                      )
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Üste Hizala (Son seçilen sabit)',
                              icon: Icons.align_vertical_top,
                              size: 18,
                              onPressed: selCount > 0
                                  ? () =>
                                        ctrl.alignSelected(AlignmentAction.top)
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Dikey Ortala (Son seçilen sabit)',
                              icon: Icons.align_vertical_center,
                              size: 18,
                              onPressed: selCount > 0
                                  ? () => ctrl.alignSelected(
                                        AlignmentAction.centerV,
                                      )
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Alta Hizala (Son seçilen sabit)',
                              icon: Icons.align_vertical_bottom,
                              size: 18,
                              onPressed: selCount > 0
                                  ? () => ctrl.alignSelected(
                                        AlignmentAction.bottom,
                                      )
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Yatay Eşit Dağıt (3+ öge)',
                              icon: Icons.view_column_outlined,
                              size: 18,
                              onPressed: selCount >= 3
                                  ? () => ctrl.alignSelected(
                                        AlignmentAction.distributeH,
                                      )
                                  : null,
                            ),
                            _toolbarIcon(
                              tooltip: 'Dikey Eşit Dağıt (3+ öge)',
                              icon: Icons.view_agenda_outlined,
                              size: 18,
                              onPressed: selCount >= 3
                                  ? () => ctrl.alignSelected(
                                        AlignmentAction.distributeV,
                                      )
                                  : null,
                            ),
                            _toolbarDivider(context),
                            _toolbarIcon(
                              tooltip: 'Uzaklaştır',
                              icon: Icons.zoom_out,
                              onPressed: () => ctrl.setZoom(state.zoom * 0.85),
                            ),
                            SizedBox(
                              width: 42,
                              child: Text(
                                '${(state.zoom * 100).round()}%',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            _toolbarIcon(
                              tooltip: 'Yakınlaştır',
                              icon: Icons.zoom_in,
                              onPressed: () => ctrl.setZoom(state.zoom * 1.15),
                            ),
                            _toolbarIcon(
                              tooltip: 'Görünümü Sıfırla (Ekrana Sığdır)',
                              icon: Icons.fit_screen,
                              onPressed: _fitCanvasToViewport,
                            ),
                            const SizedBox(width: 6),
                            Container(
                              height: 32,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Theme.of(context).dividerColor,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: state.snapGridUm,
                                  isDense: true,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 12),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 0,
                                      child: Text('Izgara: Kapalı'),
                                    ),
                                    DropdownMenuItem(
                                      value: 500,
                                      child: Text('Izgara: 0.5 mm'),
                                    ),
                                    DropdownMenuItem(
                                      value: 1000,
                                      child: Text('Izgara: 1 mm'),
                                    ),
                                    DropdownMenuItem(
                                      value: 2000,
                                      child: Text('Izgara: 2 mm'),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) ctrl.setSnapGridUm(v);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Right zone: Print & Split Save pinned flush right
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                onPressed: ws.printers.isEmpty
                                    ? null
                                    : () => _showQuickPrintDialog(
                                          context,
                                          state,
                                          ws,
                                        ),
                                style: OutlinedButton.styleFrom(
                                  fixedSize: const Size.fromHeight(36),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.print_outlined,
                                  size: 17,
                                ),
                                label: const Text(
                                  'Hızlı Yazdır',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SplitSaveButton(
                                isDirty: state.isDirty,
                                isEditingVariant: state.isEditingVariant,
                                hasVariantLayoutOverrides:
                                    state.activeVariant?.hasLayoutOverrides ??
                                    false,
                                onSave: _saveAndNotify,
                                onSaveToBase: _confirmAndPromoteToBase,
                                onResetToBase:
                                    ctrl.resetAllVariantLayoutOverrides,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // 3-Pane Studio Body
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 264,
                  child: DesignerPaletteLayersPane(
                    state: state,
                    ctrl: ctrl,
                    onTapAddItem: (kind) => _addPaletteItem(kind),
                    onSwitchToBase: () => _switchToBase(state.baseTemplate.id),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final nextSize = constraints.biggest;
                      final docKey =
                          '${state.baseTemplate.id}:${state.baseTemplate.media.widthUm}x${state.baseTemplate.media.heightUm}';
                      if (nextSize != _canvasViewportSize &&
                          nextSize.width > 0 &&
                          nextSize.height > 0) {
                        _canvasViewportSize = nextSize;
                      }
                      if (_canvasViewportSize.width > 0 &&
                          _canvasViewportSize.height > 0 &&
                          (!_initialAutoFitDone || _lastFittedDocKey != docKey)) {
                        _initialAutoFitDone = true;
                        _lastFittedDocKey = docKey;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _fitCanvasToViewport();
                        });
                      }

                      return DragTarget<CanvasDropPayload>(
                        onWillAcceptWithDetails: (_) => true,
                        onAcceptWithDetails: (details) =>
                            _handleCanvasDrop(details, state),
                        builder: (ctx, candidateData, _) {
                          final isHoveringDrop = candidateData.isNotEmpty;
                          return Container(
                            key: _canvasKey,
                            foregroundDecoration: isHoveringDrop
                                ? BoxDecoration(
                                    border: Border.all(
                                      color: const Color(0xFF0EA5E9),
                                      width: 2.5,
                                    ),
                                  )
                                : null,
                            child: Listener(
                              onPointerDown: (_) {
                                if (!_canvasFocus.hasFocus) {
                                  _canvasFocus.requestFocus();
                                }
                              },
                              child: LabelVectorCanvas(
                                effective: state.effective,
                                selectedElementIds: state.selectedElementIds,
                                anchorElementId: state.anchorElementId,
                                zoom: state.zoom,
                                panOffset: state.panOffset,
                                snapGridUm: state.snapGridUm,
                                showRulers: state.showRulers,
                                onSelectElement: (id, {bool additive = false}) =>
                                    ctrl.selectElement(id, additive: additive),
                                onSelectElements: ctrl.selectElements,
                                onCommitMultiBounds: (updates) =>
                                    ctrl.commitMultiBounds(
                                      updates,
                                      description: updates.length > 1
                                          ? '${updates.length} ögeyi taşı'
                                          : 'Konum / boyut değiştir',
                                    ),
                                onCommitRotation: (id, deg) =>
                                    ctrl.updateElementProperties(
                                      id,
                                      {ElementPropertyKeys.rotation: deg},
                                      description:
                                          'Ögeyi döndür (${deg.round()}°)',
                                    ),
                                onPanZoomChanged: (z, p) {
                                  ctrl
                                    ..setZoom(z)
                                    ..setPanOffset(p);
                                },
                                onSecondaryTapAt: (globalPos, hitId) =>
                                    _showCanvasContextMenu(
                                      context,
                                      globalPos,
                                      hitId,
                                      state,
                                    ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const VerticalDivider(width: 1),
                SizedBox(
                  width: 310,
                  child: DesignerInspectorPane(
                    state: state,
                    ctrl: ctrl,
                    printers: ws.printers,
                    onPromoteSelected: _confirmAndPromoteToBase,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbarIcon({
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
    double size = 19,
  }) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
        visualDensity: VisualDensity.compact,
        iconSize: size,
        onPressed: onPressed,
        icon: Icon(icon, size: size),
      ),
    );
  }

  Widget _toolbarDivider(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Theme.of(context).dividerColor,
    );
  }

  Future<void> _handleCanvasDrop(
    DragTargetDetails<CanvasDropPayload> details,
    DesignerState state,
  ) async {
    final renderBox =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    Offset? umPoint;
    if (renderBox != null) {
      final localPx = renderBox.globalToLocal(details.offset);
      umPoint = canvasLocalPxToLabelUm(
        localPx: localPx,
        canvasSize: renderBox.size,
        media: state.baseTemplate.media,
        zoom: state.zoom,
        panOffset: state.panOffset,
      );
    }

    final ctrl = ref.read(designerProvider.notifier);
    switch (details.data) {
      case PaletteDropPayload(:final kind):
        if (umPoint == null) {
          await _addPaletteItem(kind);
          return;
        }
        final rawX = umPoint.dx.round() - (kind.defaultWidthUm ~/ 2);
        final rawY = umPoint.dy.round() - (kind.defaultHeightUm ~/ 2);
        await _addPaletteItem(
          kind,
          xUm: snapToGrid(rawX, state.snapGridUm),
          yUm: snapToGrid(rawY, state.snapGridUm),
        );
      case LayerMoveDropPayload(:final elementId):
        final layer = state.layersTopFirst
            .where((l) => l.element.id == elementId)
            .firstOrNull;
        if (layer == null || umPoint == null) return;
        final rawX = umPoint.dx.round() - (layer.element.widthUm ~/ 2);
        final rawY = umPoint.dy.round() - (layer.element.heightUm ~/ 2);
        ctrl.moveLayerToCanvasPoint(
          elementId,
          xUm: snapToGrid(rawX, state.snapGridUm),
          yUm: snapToGrid(rawY, state.snapGridUm),
        );
      case FieldTokenDropPayload(
        :final name,
        :final textTemplate,
        :final widthUm,
        :final heightUm,
      ):
        final int xUm;
        final int yUm;
        if (umPoint != null) {
          final maxX = state.baseTemplate.media.widthUm - widthUm;
          final maxY = state.baseTemplate.media.heightUm - heightUm;
          final rawX = umPoint.dx.round() - (widthUm ~/ 2);
          final rawY = umPoint.dy.round() - (heightUm ~/ 2);
          xUm = maxX > 0
              ? snapToGrid(rawX, state.snapGridUm).clamp(0, maxX).toInt()
              : 0;
          yUm = maxY > 0
              ? snapToGrid(rawY, state.snapGridUm).clamp(0, maxY).toInt()
              : 0;
        } else {
          final spot = findEmptyPlacement(
            media: state.baseTemplate.media,
            existingElements: state.effective.elements,
            itemWidthUm: widthUm,
            itemHeightUm: heightUm,
            snapGridUm: state.snapGridUm,
          );
          xUm = spot.xUm;
          yUm = spot.yUm;
        }
        ctrl.addElement(
          TextElement(
            id: ctrl.nextElementId('fld'),
            name: name,
            xUm: xUm,
            yUm: yUm,
            widthUm: widthUm,
            heightUm: heightUm,
            text: textTemplate,
            fontSizePt: 11,
          ),
        );
    }
  }

  Future<void> _addPaletteItem(
    PaletteItemKind kind, {
    int? xUm,
    int? yUm,
  }) async {
    final ctrl = ref.read(designerProvider.notifier);
    final state = ref.read(designerProvider);
    final placement = (xUm != null && yUm != null)
        ? (xUm: xUm, yUm: yUm)
        : findEmptyPlacement(
            media: state.baseTemplate.media,
            existingElements: state.effective.elements,
            itemWidthUm: kind.defaultWidthUm,
            itemHeightUm: kind.defaultHeightUm,
            snapGridUm: state.snapGridUm,
          );
    final targetX = placement.xUm;
    final targetY = placement.yUm;

    if (kind == PaletteItemKind.image) {
      final picked = await FilePicker.platform.pickFiles(
        withData: true,
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'bmp', 'webp'],
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.first;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) return;
      ctrl.addElement(
        ImageElement(
          id: ctrl.nextElementId('img'),
          name: file.name,
          xUm: targetX,
          yUm: targetY,
          widthUm: kind.defaultWidthUm,
          heightUm: kind.defaultHeightUm,
          assetId: file.name,
          base64Data: base64Encode(bytes),
          ditheringMode: ImageDitheringMode.floydSteinberg,
        ),
      );
      return;
    }

    ctrl.addElement(
      createPaletteElement(
        kind: kind,
        id: ctrl.nextElementId(kind.name),
        xUm: targetX,
        yUm: targetY,
      ),
    );
  }

  Future<void> _showCanvasContextMenu(
    BuildContext context,
    Offset globalPos,
    String? hitElementId,
    DesignerState state,
  ) async {
    final ctrl = ref.read(designerProvider.notifier);
    final clipboard = ref.read(elementClipboardProvider);
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(globalPos.dx, globalPos.dy, 1, 1),
      Offset.zero & overlay.size,
    );

    final hitEl = hitElementId == null
        ? null
        : state.effective.elements
              .where((e) => e.id == hitElementId)
              .firstOrNull;
    final isOverridden =
        hitEl != null && state.effective.isElementOverridden(hitEl.id);

    final action = await showMenu<String>(
      context: context,
      position: position,
      items: [
        if (hitEl != null) ...[
          const PopupMenuItem(value: 'rename', child: Text('Yeniden Adlandır')),
          const PopupMenuItem(value: 'copy', child: Text('Kopyala (Ctrl+C)')),
          const PopupMenuItem(
            value: 'duplicate',
            child: Text('Çoğalt (Ctrl+D)'),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem(value: 'front', child: Text('En Öne Getir')),
          const PopupMenuItem(value: 'back', child: Text('En Arkaya Gönder')),
          PopupMenuItem(
            value: 'lock',
            child: Text(hitEl.locked ? 'Kilidi Aç' : 'Kilitle'),
          ),
          PopupMenuItem(
            value: 'toggle_print',
            child: Text(
              hitEl.printable ? 'Yazdırmayı Kapat' : 'Yazdırmayı Aç',
            ),
          ),
          const PopupMenuItem(value: 'hide', child: Text('Gizle')),
          if (state.isEditingVariant && isOverridden) ...[
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'reset_base',
              child: Text("Base'e Sıfırla"),
            ),
            const PopupMenuItem(
              value: 'promote_base',
              child: Text('Base Şablona Kaydet'),
            ),
          ],
          const PopupMenuDivider(),
          const PopupMenuItem(value: 'delete', child: Text('Sil (Delete)')),
        ] else ...[
          PopupMenuItem(
            value: 'paste',
            enabled: clipboard.hasData,
            child: const Text('Yapıştır (Ctrl+V)'),
          ),
          const PopupMenuItem(
            value: 'select_all',
            child: Text('Tümünü Seç (Ctrl+A)'),
          ),
          const PopupMenuItem(
            value: 'fit_view',
            child: Text('Görünümü Sıfırla (Sığdır)'),
          ),
        ],
      ],
    );

    if (action == null) return;
    switch (action) {
      case 'rename':
        if (hitEl != null && context.mounted) {
          final nameCtrl = TextEditingController(text: hitEl.name);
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
            ctrl.renameElement(hitEl.id, nextName.trim());
          }
        }
      case 'copy':
        if (hitEl != null) clipboard.copy(hitEl);
      case 'paste':
        final cloned = clipboard.cloneWithNewId(
          ctrl.nextElementId('el'),
          existingNames: state.layersTopFirst.map((l) => l.element.name),
        );
        if (cloned != null) ctrl.addElement(cloned);
      case 'duplicate':
        ctrl.duplicateSelected();
      case 'front':
        if (hitEl != null) ctrl.moveLayerToEdge(hitEl.id, toFront: true);
      case 'back':
        if (hitEl != null) ctrl.moveLayerToEdge(hitEl.id, toFront: false);
      case 'lock':
        if (hitEl != null) ctrl.toggleElementLock(hitEl.id);
      case 'toggle_print':
        if (hitEl != null) ctrl.toggleElementPrintable(hitEl.id);
      case 'hide':
        if (hitEl != null) ctrl.toggleElementVisibility(hitEl.id);
      case 'reset_base':
        if (hitEl != null) ctrl.resetElementToBase(hitEl.id);
      case 'promote_base':
        await _confirmAndPromoteToBase();
      case 'delete':
        ctrl.deleteSelectedElements();
      case 'select_all':
        ctrl.selectAllVisible();
      case 'fit_view':
        _fitCanvasToViewport();
    }
  }

  Future<void> _showQuickPrintDialog(
    BuildContext context,
    DesignerState state,
    WorkspaceDataState ws,
  ) async {
    const resolver = TemplateInheritanceResolver();
    final defaultPrinterId = resolver.resolveTargetPrinterId(
      base: state.baseTemplate,
      variant: state.activeVariant,
    );
    final initialPrinterId =
        defaultPrinterId ??
        (ws.printers.isNotEmpty ? ws.printers.first.id : null);

    final result = await showDialog<_QuickPrintResult>(
      context: context,
      builder: (ctx) => _QuickPrintDialog(
        state: state,
        printers: ws.printers,
        serverCounters: ws.counters,
        initialPrinterId: initialPrinterId,
      ),
    );

    if (result == null) return;
    final latestState = ref.read(designerProvider);
    final printer = ws.printers.firstWhere((p) => p.id == result.printerId);
    const varEngine = VariableEngine();
    final counterKeys = varEngine.extractCounterKeys(
      latestState.effective.elements,
      printableOnly: true,
      computedFields: latestState.baseTemplate.computedFields,
    );
    final scopes = {for (final k in counterKeys) k: result.counterScope};

    final msg = await ref.read(workspaceProvider.notifier).executePrint(
          base: latestState.baseTemplate,
          variant: latestState.activeVariant,
          targetPrinter: printer,
          copies: result.copies,
          runtimeData: result.runtimeData,
          counterScopes: scopes,
          counterStartOverrides: result.counterStartOverrides,
          persistCounterOverrides: result.persistCounterOverrides,
          useUnsavedSnapshots: true,
          printOrientationOverride: result.printOrientationOverride,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  /// Opens a clean 2-button confirmation dialog before promoting layout
  /// changes from the active Product back into its Base Template.
  Future<void> _confirmAndPromoteToBase() async {
    final state = ref.read(designerProvider);
    final v = state.activeVariant;
    if (v == null || !v.hasLayoutOverrides) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Base Şablona Kaydet'),
        content: Text(
          'Yaptığınız düzen değişiklikleri "${state.baseTemplate.name}" '
          'şablonuna kaydedilsin mi?\n\n'
          'Bu şablona bağlı tüm etiketlere yansıyacaktır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ctrl = ref.read(designerProvider.notifier);
    final count = await ctrl.promoteToBase(promoteAll: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'Base şablona kaydedildi.'
              : 'Base şablona aktarılacak değişiklik yok.',
        ),
      ),
    );
  }

  Future<void> _saveAndNotify() async {
    final ctrl = ref.read(designerProvider.notifier);
    final before = ref.read(designerProvider);
    await ctrl.saveChanges();
    if (!mounted) return;
    if (before.isEditingVariant) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '"${variantDisplayTitle(before.activeVariant!)}" kaydedildi.',
          ),
        ),
      );
    } else {
      final linkedCount = ref
          .read(workspaceProvider)
          .variants
          .where((v) => v.baseTemplateId == before.baseTemplate.id)
          .length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            linkedCount > 0
                ? 'Base şablon kaydedildi — bağlı $linkedCount etiket güncellendi.'
                : 'Base şablon kaydedildi.',
          ),
        ),
      );
    }
  }

  Future<bool> _confirmLeaveIfDirty() async {
    final ctrl = ref.read(designerProvider.notifier);
    final state = ref.read(designerProvider);
    if (!state.isDirty) return true;
    final decision = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kaydedilmemiş Değişiklikler'),
        content: Text(
          state.isEditingVariant
              ? '"${variantDisplayTitle(state.activeVariant!)}" etiketinde kaydedilmemiş değişiklikler var.'
              : '"${state.baseTemplate.name}" Base şablonunda kaydedilmemiş değişiklikler var.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('Kaydetmeden Geç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('Kaydet ve Geç'),
          ),
        ],
      ),
    );
    if (decision == null || decision == 'cancel') return false;
    if (decision == 'save') {
      await ctrl.saveChanges();
    }
    return true;
  }

  Future<void> _switchToBase(String baseId) async {
    if (!await _confirmLeaveIfDirty()) return;
    final latestWs = ref.read(workspaceProvider);
    final freshBase = latestWs.baseTemplates.firstWhere(
      (b) => b.id == baseId,
      orElse: () => ref.read(designerProvider).baseTemplate,
    );
    ref.read(designerProvider.notifier).openDocument(base: freshBase);
    _fitCanvasToViewport();
  }

  Future<void> _switchToProduct(ProductVariant product) async {
    if (!await _confirmLeaveIfDirty()) return;
    final latestWs = ref.read(workspaceProvider);
    final freshVariant = latestWs.variants.firstWhere(
      (v) => v.id == product.id,
      orElse: () => product,
    );
    final freshBase = latestWs.baseTemplates.firstWhere(
      (b) => b.id == freshVariant.baseTemplateId,
      orElse: () => ref.read(designerProvider).baseTemplate,
    );
    ref
        .read(designerProvider.notifier)
        .openDocument(base: freshBase, variant: freshVariant);
    _fitCanvasToViewport();
  }
}

/// Header product picker listing ALL products across ALL Base templates inside a
/// bounded, searchable popup (no Base templates listed here).
class _SearchableProductPickerButton extends StatelessWidget {
  const _SearchableProductPickerButton({
    required this.allProducts,
    required this.baseTemplates,
    required this.activeVariantId,
    required this.onSelectProduct,
  });

  final List<ProductVariant> allProducts;
  final List<BaseTemplate> baseTemplates;
  final String? activeVariantId;
  final ValueChanged<ProductVariant> onSelectProduct;

  @override
  Widget build(BuildContext context) {
    final active = activeVariantId == null
        ? null
        : allProducts.where((v) => v.id == activeVariantId).firstOrNull;
    final label = active != null
        ? variantDisplayTitle(active)
        : 'Etiket Seç (${allProducts.length})';

    return OutlinedButton(
      onPressed: allProducts.isEmpty
          ? null
          : () => _openSearchPicker(context),
      style: OutlinedButton.styleFrom(
        fixedSize: const Size.fromHeight(36),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 160, maxWidth: 240),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active != null ? Icons.inventory_2_outlined : Icons.search,
              size: 16,
              color: active != null ? const Color(0xFF10B981) : null,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down, size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _openSearchPicker(BuildContext context) async {
    final baseNameById = {for (final b in baseTemplates) b.id: b.name};
    final picked = await showDialog<ProductVariant>(
      context: context,
      builder: (ctx) => _ProductSearchDialog(
        allProducts: allProducts,
        baseNameById: baseNameById,
        activeVariantId: activeVariantId,
      ),
    );
    if (picked != null) {
      onSelectProduct(picked);
    }
  }
}

class _ProductSearchDialog extends StatefulWidget {
  const _ProductSearchDialog({
    required this.allProducts,
    required this.baseNameById,
    required this.activeVariantId,
  });

  final List<ProductVariant> allProducts;
  final Map<String, String> baseNameById;
  final String? activeVariantId;

  @override
  State<_ProductSearchDialog> createState() => _ProductSearchDialogState();
}

class _ProductSearchDialogState extends State<_ProductSearchDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final matches = widget.allProducts
        .where((v) {
          if (q.isEmpty) return true;
          final baseName = (widget.baseNameById[v.baseTemplateId] ?? '')
              .toLowerCase();
          return v.name.toLowerCase().contains(q) ||
              v.sku.toLowerCase().contains(q) ||
              baseName.contains(q) ||
              v.fieldValues.values.any((val) => val.toLowerCase().contains(q));
        })
        .toList(growable: false);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 420),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 18),
                  hintText: 'Etiket ara (ad, SKU, GTIN, şablon)...',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: matches.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Eşleşen etiket bulunamadı.'),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: matches.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final v = matches[i];
                          final isSelected = v.id == widget.activeVariantId;
                          final baseName =
                              widget.baseNameById[v.baseTemplateId] ?? '';
                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            leading: Icon(
                              Icons.inventory_2_outlined,
                              size: 18,
                              color: isSelected
                                  ? const Color(0xFF10B981)
                                  : null,
                            ),
                            title: Text(
                              variantDisplayTitle(v),
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: baseName.isNotEmpty
                                ? Text(
                                    baseName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11),
                                  )
                                : null,
                            onTap: () => Navigator.pop(ctx, v),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPrintResult {
  const _QuickPrintResult({
    required this.printerId,
    required this.copies,
    required this.counterScope,
    required this.runtimeData,
    required this.counterStartOverrides,
    required this.persistCounterOverrides,
    this.printOrientationOverride,
  });

  final String printerId;
  final int copies;
  final CounterScope counterScope;
  final Map<String, String> runtimeData;
  final Map<String, int> counterStartOverrides;
  final bool persistCounterOverrides;
  final LabelRotation? printOrientationOverride;
}

class _QuickPrintDialog extends StatefulWidget {
  const _QuickPrintDialog({
    required this.state,
    required this.printers,
    required this.serverCounters,
    required this.initialPrinterId,
  });

  final DesignerState state;
  final List<PrinterProfile> printers;
  final List<SerialCounter> serverCounters;
  final String? initialPrinterId;

  @override
  State<_QuickPrintDialog> createState() => _QuickPrintDialogState();
}

class _QuickPrintDialogState extends State<_QuickPrintDialog> {
  late String? _selectedPrinterId;
  late LabelRotation _printOrientation;
  int _copies = 1;
  CounterScope _counterScope = CounterScope.variant;
  Map<String, String> _runtimeData = const {};
  Map<String, int> _counterStartOverrides = const {};
  bool _persistCounterOverrides = true;

  static const _varEngine = VariableEngine();

  @override
  void initState() {
    super.initState();
    _selectedPrinterId = widget.initialPrinterId;
    _printOrientation = widget.state.baseTemplate.media.printOrientation;
  }

  @override
  Widget build(BuildContext context) {
    final effective = widget.state.effective;
    final hasCounters = _varEngine
        .extractCounterKeys(
          effective.elements,
          printableOnly: true,
          computedFields: effective.baseTemplate.computedFields,
        )
        .isNotEmpty;
    final hasPromptFields = _varEngine
        .extractPromptFieldKeys(
          effective.elements,
          computedFields: effective.baseTemplate.computedFields,
        )
        .isNotEmpty;
    final copies = _copies;

    return AlertDialog(
      title: const Text('Tasarımcıdan Hızlı Yazdır'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.state.isEditingVariant
                    ? '${widget.state.baseTemplate.name} / ${variantDisplayTitle(widget.state.activeVariant!)}'
                    : widget.state.baseTemplate.name,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (widget.state.isDirty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFF0EA5E9).withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Text(
                    'Kaydedilmemiş değişikliklerle deneme baskısı alınır (şablon kaydedilmez).',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _selectedPrinterId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Hedef Yazıcı (Değiştirilebilir)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final p in widget.printers)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(
                        '${p.name} [${p.protocolId.toUpperCase()} • ${p.host}:${p.port}]',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _selectedPrinterId = v),
              ),
              const SizedBox(height: 12),
              TouchIntStepper(
                label: 'Kopya Adedi',
                value: _copies,
                min: 1,
                max: 100000,
                presets: const [
                  TouchNumberPreset(1),
                  TouchNumberPreset(5),
                  TouchNumberPreset(10),
                  TouchNumberPreset(50),
                ],
                onChanged: (v) => setState(() => _copies = v),
              ),
              const SizedBox(height: 12),
              PrintOrientationSelector(
                label: 'Yerleşim (Baskı Yönü)',
                value: _printOrientation,
                media: widget.state.baseTemplate.media,
                compact: true,
                onChanged: (rot) => setState(() => _printOrientation = rot),
              ),
              if (hasCounters) ...[
                const SizedBox(height: 12),
                TouchSegmentedTabs<CounterScope>(
                  label: 'Sayaç Kapsamı',
                  value: _counterScope,
                  options: const [
                    TouchTabOption(
                      value: CounterScope.variant,
                      label: 'Etikete Özel',
                    ),
                    TouchTabOption(
                      value: CounterScope.base,
                      label: 'Base Şablon',
                    ),
                    TouchTabOption(
                      value: CounterScope.global,
                      label: 'Global',
                    ),
                  ],
                  onChanged: (v) => setState(() {
                    _counterScope = v;
                    _counterStartOverrides = const {};
                  }),
                ),
              ],
              if (hasPromptFields || hasCounters) ...[
                const Divider(height: 22),
                PrintPromptPanel(
                  effective: effective,
                  counterScope: _counterScope,
                  serverCounters: widget.serverCounters,
                  copies: copies,
                  fieldOverrides: _runtimeData,
                  counterStartOverrides: _counterStartOverrides,
                  persistCounterOverrides: _persistCounterOverrides,
                  compact: true,
                  onFieldChanged: (k, v) => setState(() {
                    _runtimeData = {..._runtimeData, k: v};
                  }),
                  onCounterStartChanged: (k, startVal) => setState(() {
                    final next = Map<String, int>.from(_counterStartOverrides);
                    if (startVal == null) {
                      next.remove(k);
                    } else {
                      next[k] = startVal;
                    }
                    _counterStartOverrides = next;
                  }),
                  onPersistChanged: (v) =>
                      setState(() => _persistCounterOverrides = v),
                ),
              ],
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
          onPressed: _selectedPrinterId == null
              ? null
              : () => Navigator.pop(
                  context,
                  _QuickPrintResult(
                    printerId: _selectedPrinterId!,
                    copies: _copies.clamp(1, 100000),
                    counterScope: _counterScope,
                    runtimeData: _runtimeData,
                    counterStartOverrides: _counterStartOverrides,
                    persistCounterOverrides: _persistCounterOverrides,
                    printOrientationOverride: _printOrientation,
                  ),
                ),
          icon: const Icon(Icons.print, size: 18),
          label: const Text('Yazdır'),
        ),
      ],
    );
  }
}

/// Split Save button:
/// - Primary `Kaydet` button stays disabled until a change is made (`isDirty`).
/// - In Product mode, attaches a joined `▼` dropdown menu with
///   `Base Şablona Kaydet` and `Yerleşimi Base'e Sıfırla`.
class _SplitSaveButton extends StatelessWidget {
  const _SplitSaveButton({
    required this.isDirty,
    required this.isEditingVariant,
    required this.hasVariantLayoutOverrides,
    required this.onSave,
    required this.onSaveToBase,
    required this.onResetToBase,
  });

  final bool isDirty;
  final bool isEditingVariant;
  final bool hasVariantLayoutOverrides;
  final VoidCallback onSave;
  final VoidCallback onSaveToBase;
  final VoidCallback onResetToBase;

  @override
  Widget build(BuildContext context) {
    if (!isEditingVariant) {
      return FilledButton.icon(
        onPressed: isDirty ? onSave : null,
        style: FilledButton.styleFrom(
          fixedSize: const Size.fromHeight(36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: const Icon(Icons.save, size: 17),
        label: const Text('Kaydet', style: TextStyle(fontSize: 13)),
      );
    }

    final cs = Theme.of(context).colorScheme;
    final menuEnabled = hasVariantLayoutOverrides;
    final menuBg = menuEnabled
        ? cs.primary
        : cs.onSurface.withValues(alpha: 0.12);
    final menuFg = menuEnabled
        ? cs.onPrimary
        : cs.onSurface.withValues(alpha: 0.38);

    return SizedBox(
      height: 36,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: isDirty ? onSave : null,
            style: FilledButton.styleFrom(
              fixedSize: const Size.fromHeight(36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.horizontal(left: Radius.circular(8)),
              ),
            ),
            icon: const Icon(Icons.save, size: 17),
            label: const Text('Kaydet', style: TextStyle(fontSize: 13)),
          ),
          Container(
            width: 1,
            color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
          ),
          Material(
            color: menuBg,
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: PopupMenuButton<String>(
              tooltip: 'Base şablona kaydet / sıfırla',
              enabled: menuEnabled,
              offset: const Offset(0, 38),
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'save_to_base') {
                  onSaveToBase();
                } else if (value == 'reset_to_base') {
                  onResetToBase();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'save_to_base',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.publish, size: 18),
                    title: Text('Base Şablona Kaydet'),
                  ),
                ),
                PopupMenuItem(
                  value: 'reset_to_base',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.restart_alt, size: 18),
                    title: Text("Yerleşimi Base'e Sıfırla"),
                  ),
                ),
              ],
              child: SizedBox(
                width: 32,
                height: 36,
                child: Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: menuFg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
