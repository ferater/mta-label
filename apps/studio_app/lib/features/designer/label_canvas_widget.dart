/// Custom LeafRenderObjectWidget / RenderBox 2D Vector Label Canvas.
///
/// Features:
/// - Crisp vector zoom (25%–800%) with constant-logical-pixel overlays (`1/zoom`)
/// - 8-direction resize handles (NW, N, NE, E, SE, S, SW, W)
/// - Multi-selection (`Shift+Click` and empty-area Marquee box drag)
/// - Multi-element simultaneous move with element-to-element & label-center smart snap guides
/// - Locked element protection and millimeter rulers
library;

import 'dart:math' as math;

import 'package:barcode/barcode.dart' as bc;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'canvas_geometry.dart';
import 'image_preview_cache.dart';

const double _pxPerMmAt100 = 4.0;
const double _pxPerUmAt100 = _pxPerMmAt100 / 1000.0;
const double _rulerThickness = 22.0;
const double _rotationKnobOffsetPx = 22.0;

enum _DragMode { none, move, resize, rotate, marquee, pan }

/// Converts a local canvas pointer offset (logical px) into label micrometers.
Offset canvasLocalPxToLabelUm({
  required Offset localPx,
  required Size canvasSize,
  required MediaSpec media,
  required double zoom,
  required Offset panOffset,
}) {
  final scale = _pxPerUmAt100 * zoom;
  final labelW = media.widthUm * scale;
  final labelH = media.heightUm * scale;
  final originX = (canvasSize.width - labelW) / 2.0 + panOffset.dx;
  final originY = (canvasSize.height - labelH) / 2.0 + panOffset.dy;
  return Offset((localPx.dx - originX) / scale, (localPx.dy - originY) / scale);
}

/// Interactive 2D vector canvas backed directly by [LabelCanvasRenderBox].
class LabelVectorCanvas extends LeafRenderObjectWidget {
  const LabelVectorCanvas({
    super.key,
    required this.effective,
    required this.selectedElementIds,
    required this.anchorElementId,
    required this.zoom,
    required this.panOffset,
    required this.snapGridUm,
    required this.showRulers,
    this.layoutLocked = false,
    required this.onSelectElement,
    required this.onSelectElements,
    required this.onCommitMultiBounds,
    this.onCommitRotation,
    required this.onPanZoomChanged,
    this.onSecondaryTapAt,
  });

  final EffectiveTemplate effective;
  final Set<String> selectedElementIds;
  final String? anchorElementId;
  final double zoom;
  final Offset panOffset;
  final int snapGridUm;
  final bool showRulers;
  final bool layoutLocked;
  final void Function(String? elementId, {bool additive}) onSelectElement;
  final ValueChanged<Iterable<String>> onSelectElements;
  final ValueChanged<Map<String, ElementBounds>> onCommitMultiBounds;
  final void Function(String elementId, double rotationDegrees)?
  onCommitRotation;
  final void Function(double zoom, Offset panOffset) onPanZoomChanged;
  final void Function(Offset globalPosition, String? hitElementId)?
  onSecondaryTapAt;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return LabelCanvasRenderBox(
      effective: effective,
      selectedElementIds: selectedElementIds,
      anchorElementId: anchorElementId,
      zoom: zoom,
      panOffset: panOffset,
      snapGridUm: snapGridUm,
      showRulers: showRulers,
      layoutLocked: layoutLocked,
      onSelectElement: onSelectElement,
      onSelectElements: onSelectElements,
      onCommitMultiBounds: onCommitMultiBounds,
      onCommitRotation: onCommitRotation,
      onPanZoomChanged: onPanZoomChanged,
      onSecondaryTapAt: onSecondaryTapAt,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant LabelCanvasRenderBox renderObject,
  ) {
    renderObject
      ..effective = effective
      ..selectedElementIds = selectedElementIds
      ..anchorElementId = anchorElementId
      ..zoom = zoom
      ..panOffset = panOffset
      ..snapGridUm = snapGridUm
      ..showRulers = showRulers
      ..layoutLocked = layoutLocked
      ..onSelectElement = onSelectElement
      ..onSelectElements = onSelectElements
      ..onCommitMultiBounds = onCommitMultiBounds
      ..onCommitRotation = onCommitRotation
      ..onPanZoomChanged = onPanZoomChanged
      ..onSecondaryTapAt = onSecondaryTapAt;
  }
}

class LabelCanvasRenderBox extends RenderBox {
  LabelCanvasRenderBox({
    required EffectiveTemplate effective,
    required Set<String> selectedElementIds,
    required String? anchorElementId,
    required double zoom,
    required Offset panOffset,
    required int snapGridUm,
    required bool showRulers,
    bool layoutLocked = false,
    required this.onSelectElement,
    required this.onSelectElements,
    required this.onCommitMultiBounds,
    this.onCommitRotation,
    required this.onPanZoomChanged,
    this.onSecondaryTapAt,
  }) : _effective = effective,
       _selectedElementIds = selectedElementIds,
       _anchorElementId = anchorElementId,
       _zoom = zoom,
       _panOffset = panOffset,
       _snapGridUm = snapGridUm,
       _showRulers = showRulers,
       _layoutLocked = layoutLocked;

  EffectiveTemplate _effective;
  Set<String> _selectedElementIds;
  String? _anchorElementId;
  double _zoom;
  Offset _panOffset;
  int _snapGridUm;
  bool _showRulers;
  bool _layoutLocked;

  void Function(String? elementId, {bool additive}) onSelectElement;
  ValueChanged<Iterable<String>> onSelectElements;
  ValueChanged<Map<String, ElementBounds>> onCommitMultiBounds;
  void Function(String elementId, double rotationDegrees)? onCommitRotation;
  void Function(double zoom, Offset panOffset) onPanZoomChanged;
  void Function(Offset globalPosition, String? hitElementId)? onSecondaryTapAt;

  final CanvasImagePreviewCache _imageCache = CanvasImagePreviewCache();

  @override
  void dispose() {
    _imageCache.dispose();
    super.dispose();
  }

  // Ephemeral 60fps gesture state (commits 1 Command on pointer-up)
  _DragMode _dragMode = _DragMode.none;
  Offset _dragStartLocal = Offset.zero;
  Offset _dragCurrentLocal = Offset.zero;
  Offset _panStart = Offset.zero;
  ResizeHandle? _activeHandle;
  String? _resizeElementId;
  double _resizeRotationDegrees = 0.0;
  String? _rotateElementId;
  double _origRotationDegrees = 0.0;
  double? _previewRotationDegrees;
  bool _rotateSnapping = false;
  Map<String, ElementBounds> _dragOrigBounds = const {};
  Map<String, ElementBounds> _previewBounds = const {};
  List<int> _verticalGuidesUm = const [];
  List<int> _horizontalGuidesUm = const [];

  static const _variableEngine = VariableEngine();

  set effective(EffectiveTemplate v) {
    if (_effective == v) return;
    _effective = v;
    markNeedsPaint();
  }

  set selectedElementIds(Set<String> v) {
    if (_selectedElementIds.length == v.length &&
        _selectedElementIds.containsAll(v)) {
      return;
    }
    _selectedElementIds = v;
    markNeedsPaint();
  }

  set anchorElementId(String? v) {
    if (_anchorElementId == v) return;
    _anchorElementId = v;
    markNeedsPaint();
  }

  set zoom(double v) {
    if (_zoom == v) return;
    _zoom = v;
    markNeedsPaint();
  }

  set panOffset(Offset v) {
    if (_panOffset == v) return;
    _panOffset = v;
    markNeedsPaint();
  }

  set snapGridUm(int v) {
    if (_snapGridUm == v) return;
    _snapGridUm = v;
    markNeedsPaint();
  }

  set showRulers(bool v) {
    if (_showRulers == v) return;
    _showRulers = v;
    markNeedsPaint();
  }

  set layoutLocked(bool v) {
    if (_layoutLocked == v) return;
    _layoutLocked = v;
    if (v && _dragMode != _DragMode.pan) {
      _clearDrag();
    } else {
      markNeedsPaint();
    }
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTestSelf(Offset position) => true;

  Offset _labelOriginPx() {
    final media = _effective.baseTemplate.media;
    final labelW = media.widthUm * _pxPerUmAt100 * _zoom;
    final labelH = media.heightUm * _pxPerUmAt100 * _zoom;
    final cx = (size.width - labelW) / 2.0 + _panOffset.dx;
    final cy = (size.height - labelH) / 2.0 + _panOffset.dy;
    return Offset(cx, cy);
  }

  Offset _localToUm(Offset local) {
    final origin = _labelOriginPx();
    final scale = _pxPerUmAt100 * _zoom;
    return Offset(
      (local.dx - origin.dx) / scale,
      (local.dy - origin.dy) / scale,
    );
  }

  Rect _boundsToPx(ElementBounds b) {
    final origin = _labelOriginPx();
    final scale = _pxPerUmAt100 * _zoom;
    return Rect.fromLTWH(
      origin.dx + b.xUm * scale,
      origin.dy + b.yUm * scale,
      b.widthUm * scale,
      b.heightUm * scale,
    );
  }

  ElementBounds _currentBounds(LabelElement el) =>
      _previewBounds[el.id] ?? ElementBounds.fromElement(el);

  double _currentRotationDegrees(LabelElement el) =>
      (_rotateElementId == el.id && _previewRotationDegrees != null)
          ? _previewRotationDegrees!
          : el.rotationDegrees;

  Rect _elementRectPx(LabelElement el) => _boundsToPx(_currentBounds(el));

  Map<ResizeHandle, Offset> _handleCenters(Rect r) => {
    ResizeHandle.nw: r.topLeft,
    ResizeHandle.n: r.topCenter,
    ResizeHandle.ne: r.topRight,
    ResizeHandle.e: r.centerRight,
    ResizeHandle.se: r.bottomRight,
    ResizeHandle.s: r.bottomCenter,
    ResizeHandle.sw: r.bottomLeft,
    ResizeHandle.w: r.centerLeft,
  };

  Offset _rotationKnobCenter(Rect r, double rotationDegrees) {
    final unrotatedKnob = Offset(r.center.dx, r.top - _rotationKnobOffsetPx);
    final rotated = rotatePointAroundCenter(
      px: unrotatedKnob.dx,
      py: unrotatedKnob.dy,
      cx: r.center.dx,
      cy: r.center.dy,
      degrees: rotationDegrees,
    );
    return Offset(rotated.x, rotated.y);
  }

  bool _hitTestRotationKnob(Offset localPos, Rect rect, double rotationDegrees) {
    final center = _rotationKnobCenter(rect, rotationDegrees);
    return (localPos - center).distance <= 11.0;
  }

  ResizeHandle? _hitTestResizeHandle(
    Offset localPos,
    Rect rect,
    double rotationDegrees,
  ) {
    final unrotated = rotatePointAroundCenter(
      px: localPos.dx,
      py: localPos.dy,
      cx: rect.center.dx,
      cy: rect.center.dy,
      degrees: -rotationDegrees,
    );
    final testPt = Offset(unrotated.x, unrotated.y);
    for (final entry in _handleCenters(rect).entries) {
      final hit = Rect.fromCenter(center: entry.value, width: 14, height: 14);
      if (hit.contains(testPt)) return entry.key;
    }
    return null;
  }

  LabelElement? _hitTestTopElement(Offset localPos) {
    final scale = _pxPerUmAt100 * _zoom;
    for (final el in _effective.elements.reversed) {
      if (!el.visible) continue;
      final rect = _elementRectPx(el);
      final strokePx = el is ShapeElement
          ? math.max(1.0, el.strokeWidthUm * scale)
          : 1.0;
      if (hitTestElementPx(
        element: el,
        leftPx: rect.left,
        topPx: rect.top,
        widthPx: rect.width,
        heightPx: rect.height,
        pointX: localPos.dx,
        pointY: localPos.dy,
        strokeWidthPx: strokePx,
      )) {
        return el;
      }
    }
    return null;
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerScrollEvent) {
      final delta = event.scrollDelta.dy;
      final factor = delta < 0 ? 1.12 : 0.89;
      final nextZoom = (_zoom * factor).clamp(0.25, 8.0);
      onPanZoomChanged(nextZoom, _panOffset);
      return;
    }

    if (event is PointerDownEvent) {
      _dragStartLocal = event.localPosition;
      _dragCurrentLocal = event.localPosition;
      final isAlt = HardwareKeyboard.instance.isAltPressed;
      final isShift = HardwareKeyboard.instance.isShiftPressed;

      // Right-click opens studio context menu (border-aware for hollow shapes)
      if (event.buttons == kSecondaryMouseButton) {
        final hit = _hitTestTopElement(event.localPosition);
        if (hit != null && !_selectedElementIds.contains(hit.id)) {
          onSelectElement(hit.id, additive: false);
        }
        onSecondaryTapAt?.call(event.position, hit?.id);
        return;
      }

      // Middle mouse button or Alt+drag pans viewport
      if (event.buttons == kMiddleMouseButton || isAlt) {
        _dragMode = _DragMode.pan;
        _panStart = _panOffset;
        return;
      }

      // 1. Check rotation knob & all 8 resize handles when a single unlocked element is selected
      if (!_layoutLocked && _selectedElementIds.length == 1) {
        final selected = _findElement(_selectedElementIds.first);
        if (selected != null && selected.visible && !selected.locked) {
          final selRect = _elementRectPx(selected);
          final selDeg = _currentRotationDegrees(selected);
          if (selected is! BarcodeElement &&
              _hitTestRotationKnob(event.localPosition, selRect, selDeg)) {
            _dragMode = _DragMode.rotate;
            _rotateElementId = selected.id;
            _origRotationDegrees = selected.rotationDegrees;
            _previewRotationDegrees = selected.rotationDegrees;
            _rotateSnapping = isShift;
            markNeedsPaint();
            return;
          }
          final handle = _hitTestResizeHandle(
            event.localPosition,
            selRect,
            selDeg,
          );
          if (handle != null) {
            _dragMode = _DragMode.resize;
            _activeHandle = handle;
            _resizeElementId = selected.id;
            _resizeRotationDegrees = selected.rotationDegrees;
            _dragOrigBounds = {selected.id: ElementBounds.fromElement(selected)};
            return;
          }
        }
      }

      // 2. Hit-test elements top-to-bottom (border-aware for hollow frames)
      final hit = _hitTestTopElement(event.localPosition);

      if (hit == null) {
        if (!isShift) onSelectElement(null, additive: false);
        if (!_layoutLocked) {
          _dragMode = _DragMode.marquee;
          markNeedsPaint();
        }
        return;
      }

      if (isShift) {
        onSelectElement(hit.id, additive: true);
        return;
      }

      // If clicking an already-selected element inside a multi-selection,
      // preserve multi-selection so the entire group drags together!
      final activeSelection = _selectedElementIds.contains(hit.id)
          ? _selectedElementIds
          : {hit.id};
      if (!_selectedElementIds.contains(hit.id)) {
        onSelectElement(hit.id, additive: false);
      }

      if (_layoutLocked) return;

      final movable = <String, ElementBounds>{};
      for (final id in activeSelection) {
        final el = _findElement(id);
        if (el != null && el.visible && !el.locked) {
          movable[id] = ElementBounds.fromElement(el);
        }
      }
      if (movable.isNotEmpty) {
        _dragMode = _DragMode.move;
        _dragOrigBounds = movable;
      }
      return;
    }

    if (event is PointerMoveEvent) {
      _dragCurrentLocal = event.localPosition;

      if (_dragMode == _DragMode.pan) {
        final delta = event.localPosition - _dragStartLocal;
        onPanZoomChanged(_zoom, _panStart + delta);
        return;
      }

      if (_dragMode == _DragMode.marquee) {
        markNeedsPaint();
        return;
      }

      if (_dragMode == _DragMode.move && _dragOrigBounds.isNotEmpty) {
        final startUm = _localToUm(_dragStartLocal);
        final currUm = _localToUm(event.localPosition);
        final rawDx = (currUm.dx - startUm.dx).round();
        final rawDy = (currUm.dy - startUm.dy).round();

        final movingUnion = unionBounds(_dragOrigBounds.values);
        final otherBounds = <ElementBounds>[
          for (final el in _effective.elements)
            if (el.visible && !_dragOrigBounds.containsKey(el.id))
              ElementBounds.fromElement(el),
        ];
        final media = _effective.baseTemplate.media;

        final snap = computeSmartSnap(
          originalMoving: movingUnion,
          rawDxUm: rawDx,
          rawDyUm: rawDy,
          otherElements: otherBounds,
          labelWidthUm: media.widthUm,
          labelHeightUm: media.heightUm,
          snapGridUm: _snapGridUm,
        );

        _verticalGuidesUm = snap.verticalGuidesUm;
        _horizontalGuidesUm = snap.horizontalGuidesUm;
        _previewBounds = {
          for (final e in _dragOrigBounds.entries)
            e.key: e.value.translate(snap.snappedDxUm, snap.snappedDyUm),
        };
        markNeedsPaint();
        return;
      }

      if (_dragMode == _DragMode.rotate && _rotateElementId != null) {
        final el = _findElement(_rotateElementId!);
        if (el != null) {
          final rect = _elementRectPx(el);
          final snap15 = HardwareKeyboard.instance.isShiftPressed;
          _rotateSnapping = snap15;
          _previewRotationDegrees = computeRotationAngleDegrees(
            centerX: rect.center.dx,
            centerY: rect.center.dy,
            pointerX: event.localPosition.dx,
            pointerY: event.localPosition.dy,
            snapTo15Deg: snap15,
          );
          markNeedsPaint();
        }
        return;
      }

      if (_dragMode == _DragMode.resize &&
          _resizeElementId != null &&
          _activeHandle != null) {
        final startUm = _localToUm(_dragStartLocal);
        final currUm = _localToUm(event.localPosition);
        final orig = _dragOrigBounds[_resizeElementId!]!;
        final next = computeResizedBounds(
          original: orig,
          handle: _activeHandle!,
          dxUm: (currUm.dx - startUm.dx).round(),
          dyUm: (currUm.dy - startUm.dy).round(),
          snapGridUm: _snapGridUm,
          rotationDegrees: _resizeRotationDegrees,
        );
        _previewBounds = {_resizeElementId!: next};
        markNeedsPaint();
        return;
      }
    }

    if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_dragMode == _DragMode.marquee) {
        final rectPx = Rect.fromPoints(_dragStartLocal, _dragCurrentLocal);
        if (rectPx.width > 4 || rectPx.height > 4) {
          final p1 = _localToUm(rectPx.topLeft);
          final p2 = _localToUm(rectPx.bottomRight);
          final marqueeUm = ElementBounds(
            xUm: p1.dx.round(),
            yUm: p1.dy.round(),
            widthUm: math.max(1, (p2.dx - p1.dx).round()),
            heightUm: math.max(1, (p2.dy - p1.dy).round()),
          );
          final picked = <String>{};
          for (final el in _effective.elements) {
            if (!el.visible) continue;
            if (marqueeIntersectsElementUm(element: el, marqueeUm: marqueeUm)) {
              picked.add(el.id);
            }
          }
          onSelectElements(picked);
        }
        _clearDrag();
        return;
      }

      if (_dragMode == _DragMode.rotate &&
          _rotateElementId != null &&
          _previewRotationDegrees != null) {
        final targetId = _rotateElementId!;
        final nextDeg = _previewRotationDegrees!;
        final origDeg = _origRotationDegrees;
        _clearDrag();
        if ((nextDeg - origDeg).abs() >= 0.01) {
          onCommitRotation?.call(targetId, nextDeg);
        }
        return;
      }

      if ((_dragMode == _DragMode.move || _dragMode == _DragMode.resize) &&
          _previewBounds.isNotEmpty) {
        final changed = <String, ElementBounds>{};
        for (final entry in _previewBounds.entries) {
          if (entry.value != _dragOrigBounds[entry.key]) {
            changed[entry.key] = entry.value;
          }
        }
        _clearDrag();
        if (changed.isNotEmpty) {
          onCommitMultiBounds(changed);
        }
      } else {
        _clearDrag();
      }
    }
  }

  void _clearDrag() {
    _dragMode = _DragMode.none;
    _activeHandle = null;
    _resizeElementId = null;
    _resizeRotationDegrees = 0.0;
    _rotateElementId = null;
    _previewRotationDegrees = null;
    _rotateSnapping = false;
    _dragOrigBounds = const {};
    _previewBounds = const {};
    _verticalGuidesUm = const [];
    _horizontalGuidesUm = const [];
    markNeedsPaint();
  }

  LabelElement? _findElement(String id) {
    for (final el in _effective.elements) {
      if (el.id == id) return el;
    }
    return null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.clipRect(Offset.zero & size);

    // 1. Studio dark-slate backdrop
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF1E293B),
    );

    final origin = _labelOriginPx();
    final scale = _pxPerUmAt100 * _zoom;
    final media = _effective.baseTemplate.media;
    final labelRect = Rect.fromLTWH(
      origin.dx,
      origin.dy,
      media.widthUm * scale,
      media.heightUm * scale,
    );

    // 2. White label stock + shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        labelRect.shift(const Offset(0, 6)),
        const Radius.circular(4),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRect(labelRect, Paint()..color = Colors.white);

    // 3. Snap grid
    if (_snapGridUm > 0 && _snapGridUm * scale >= 6) {
      final gridPaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..strokeWidth = 0.7;
      final stepPx = _snapGridUm * scale;
      for (var x = labelRect.left + stepPx; x < labelRect.right; x += stepPx) {
        canvas.drawLine(
          Offset(x, labelRect.top),
          Offset(x, labelRect.bottom),
          gridPaint,
        );
      }
      for (var y = labelRect.top + stepPx; y < labelRect.bottom; y += stepPx) {
        canvas.drawLine(
          Offset(labelRect.left, y),
          Offset(labelRect.right, y),
          gridPaint,
        );
      }
    }

    // 4. Resolved elements (merge Base defaults < Variant field values)
    final previewFields = <String, String>{
      ..._effective.baseTemplate.defaultFieldValues,
      ...?_effective.variant?.fieldValues,
    };
    final counterKeys = _variableEngine.extractCounterKeys(_effective.elements);
    final previewCounters = <String, String>{
      for (final key in counterKeys)
        key: (_effective.baseTemplate.counterDefaults[key] ??
                const CounterConfig())
            .formatValue(
              (_effective.baseTemplate.counterDefaults[key] ??
                      const CounterConfig())
                  .startValue,
            ),
    };
    canvas.save();
    canvas.clipRect(labelRect);
    for (final el in _effective.elements) {
      if (!el.visible) continue;
      _paintElement(
        canvas,
        el,
        _elementRectPx(el),
        previewFields,
        previewCounters,
      );
    }
    canvas.restore();

    // 5. Smart element-to-element & label-center snap guides
    final guidePaint = Paint()
      ..color = const Color(0xFF06B6D4)
      ..strokeWidth = 1.1;
    for (final gxUm in _verticalGuidesUm) {
      final gx = origin.dx + gxUm * scale;
      canvas.drawLine(
        Offset(gx, labelRect.top - 16),
        Offset(gx, labelRect.bottom + 16),
        guidePaint,
      );
    }
    for (final gyUm in _horizontalGuidesUm) {
      final gy = origin.dy + gyUm * scale;
      canvas.drawLine(
        Offset(labelRect.left - 16, gy),
        Offset(labelRect.right + 16, gy),
        guidePaint,
      );
    }

    // 6. Selection boxes, override outlines & 8 resize handles
    final selectedBoundsList = <ElementBounds>[];
    for (final el in _effective.elements) {
      if (!el.visible) continue;
      final isSelected = _selectedElementIds.contains(el.id);
      final isOverridden = _effective.isElementOverridden(el.id);
      if (!isSelected && !isOverridden) continue;

      final b = _currentBounds(el);
      final rect = _boundsToPx(b);
      final deg = _currentRotationDegrees(el);
      if (isSelected) selectedBoundsList.add(b);

      canvas.save();
      if (deg != 0.0) {
        canvas.translate(rect.center.dx, rect.center.dy);
        canvas.rotate(deg * math.pi / 180.0);
        canvas.translate(-rect.center.dx, -rect.center.dy);
      }

      if (isOverridden && !isSelected) {
        canvas.drawRect(
          rect,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      if (isSelected) {
        final isAnchorInMulti =
            _selectedElementIds.length > 1 && el.id == _anchorElementId;
        final selColor = el.locked
            ? const Color(0xFF94A3B8)
            : (isAnchorInMulti
                  ? const Color(0xFF10B981) // Emerald: fixed alignment anchor
                  : (isOverridden
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF0EA5E9)));
        canvas.drawRect(
          rect,
          Paint()
            ..color = selColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = isAnchorInMulti ? 2.4 : 1.6,
        );

        // Draw all 8 handles + free rotation knob ONLY for single unlocked selection
        if (!_layoutLocked && _selectedElementIds.length == 1 && !el.locked) {
          for (final center in _handleCenters(rect).values) {
            final handle = Rect.fromCenter(center: center, width: 8, height: 8);
            canvas.drawRect(handle, Paint()..color = Colors.white);
            canvas.drawRect(
              handle,
              Paint()
                ..color = selColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.6,
            );
          }

          if (el is! BarcodeElement) {
            final topCenter = rect.topCenter;
            final knobCenter = Offset(
              topCenter.dx,
              topCenter.dy - _rotationKnobOffsetPx,
            );
            canvas.drawLine(
              topCenter,
              knobCenter,
              Paint()
                ..color = selColor
                ..strokeWidth = 1.4,
            );
            canvas.drawCircle(knobCenter, 5.5, Paint()..color = Colors.white);
            canvas.drawCircle(
              knobCenter,
              5.5,
              Paint()
                ..color = selColor
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.8,
            );
            canvas.drawCircle(knobCenter, 1.8, Paint()..color = selColor);
          }
        }
      }
      canvas.restore();

      // Live angle badge while interactively rotating
      if (_dragMode == _DragMode.rotate &&
          _rotateElementId == el.id &&
          _previewRotationDegrees != null) {
        final knobPos = _rotationKnobCenter(rect, deg);
        final badgeText = _rotateSnapping
            ? '${deg.round()}° (15°)'
            : '${deg.round()}°';
        final tp = TextPainter(
          text: TextSpan(
            text: badgeText,
            style: const TextStyle(
              fontFamily: 'Roboto',
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: knobPos.translate(0, -18),
            width: tp.width + 12,
            height: tp.height + 6,
          ),
          const Radius.circular(4),
        );
        canvas.drawRRect(pill, Paint()..color = const Color(0xFF0F172A));
        tp.paint(
          canvas,
          Offset(pill.left + 6, pill.top + 3),
        );
      }
    }

    // Multi-selection group outline
    if (selectedBoundsList.length > 1) {
      final groupRect = _boundsToPx(unionBounds(selectedBoundsList));
      canvas.drawRect(
        groupRect.inflate(3),
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // 7. Marquee selection box
    if (_dragMode == _DragMode.marquee) {
      final mRect = Rect.fromPoints(_dragStartLocal, _dragCurrentLocal);
      canvas.drawRect(
        mRect,
        Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: 0.16),
      );
      canvas.drawRect(
        mRect,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // 8. Millimeter Rulers & Roll Feed Direction Indicator (NiceLabel-style)
    _paintFeedDirectionIndicator(canvas, labelRect, media);
    if (_showRulers) {
      _paintRulers(canvas, origin, scale);
    }

    canvas.restore();
  }

  /// Draws a crisp leading-edge feed-direction arrow & physical roll badge
  /// outside the active exit edge of [labelRect] (`0°` top ↑, `90°` left ←,
  /// `180°` bottom ↓, `270°` right →).
  void _paintFeedDirectionIndicator(
    Canvas canvas,
    Rect labelRect,
    MediaSpec media,
  ) {
    final orient = media.printOrientation;
    const color = Color(0xFF10B981);
    final arrowPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final physW = DotConverter.umToMm(media.physicalWidthUm).toStringAsFixed(0);
    final physH = DotConverter.umToMm(media.physicalHeightUm).toStringAsFixed(0);
    final badgeText = orient == LabelRotation.deg0
        ? 'Çıkış Yönü ↑  ($physW×$physH mm)'
        : 'Çıkış Yönü ${orient.degrees}°  •  Rulo: $physW×$physH mm';

    final tp = TextPainter(
      text: TextSpan(
        text: badgeText,
        style: const TextStyle(
          color: Color(0xFF10B981),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    void drawArrow(Offset start, Offset end) {
      canvas.drawLine(start, end, arrowPaint);
      final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
      const headLen = 7.0;
      const spread = 0.52;
      final p1 = Offset(
        end.dx - headLen * math.cos(angle - spread),
        end.dy - headLen * math.sin(angle - spread),
      );
      final p2 = Offset(
        end.dx - headLen * math.cos(angle + spread),
        end.dy - headLen * math.sin(angle + spread),
      );
      canvas.drawLine(end, p1, arrowPaint);
      canvas.drawLine(end, p2, arrowPaint);
    }

    switch (orient) {
      case LabelRotation.deg0:
        final cx = labelRect.center.dx;
        final baseY = labelRect.top - 8;
        drawArrow(Offset(cx, baseY), Offset(cx, baseY - 14));
        tp.paint(canvas, Offset(cx + 10, baseY - 14));
      case LabelRotation.deg180:
        final cx = labelRect.center.dx;
        final baseY = labelRect.bottom + 8;
        drawArrow(Offset(cx, baseY), Offset(cx, baseY + 14));
        tp.paint(canvas, Offset(cx + 10, baseY));
      case LabelRotation.deg90:
        final cy = labelRect.center.dy;
        final baseX = labelRect.left - 8;
        drawArrow(Offset(baseX, cy), Offset(baseX - 14, cy));
        canvas.save();
        canvas.translate(baseX - 24, cy + tp.width / 2);
        canvas.rotate(-math.pi / 2);
        tp.paint(canvas, Offset.zero);
        canvas.restore();
      case LabelRotation.deg270:
        final cy = labelRect.center.dy;
        final baseX = labelRect.right + 8;
        drawArrow(Offset(baseX, cy), Offset(baseX + 14, cy));
        canvas.save();
        canvas.translate(baseX + 24, cy - tp.width / 2);
        canvas.rotate(math.pi / 2);
        tp.paint(canvas, Offset.zero);
        canvas.restore();
    }
  }

  void _paintElement(
    Canvas canvas,
    LabelElement el,
    Rect rect,
    Map<String, String> fields,
    Map<String, String> previewCounters,
  ) {
    canvas.save();
    final deg = _currentRotationDegrees(el);
    if (deg != 0.0) {
      canvas.translate(rect.center.dx, rect.center.dy);
      canvas.rotate(deg * math.pi / 180.0);
      canvas.translate(-rect.center.dx, -rect.center.dy);
    }

    if (!el.printable) {
      canvas.saveLayer(
        rect.inflate(4),
        Paint()..color = const Color(0x78FFFFFF),
      );
    }

    switch (el) {
      case TextElement():
        final resolved = _variableEngine.evaluate(
          el.text,
          fields: fields,
          computedFields: _effective.baseTemplate.computedFields,
          counterValues: previewCounters,
        );
        if (el.invertColors) {
          canvas.drawRect(rect, Paint()..color = Colors.black);
        }
        final fontPx =
            DotConverter.ptToUm(el.fontSizePt) * _pxPerUmAt100 * _zoom;
        final textPainter = TextPainter(
          text: TextSpan(
            text: resolved.isEmpty ? el.text : resolved,
            style: TextStyle(
              fontFamily: 'Roboto',
              color: el.invertColors ? Colors.white : Colors.black,
              fontSize: fontPx.clamp(4.0, 220.0),
              fontWeight: el.bold ? FontWeight.bold : FontWeight.normal,
              fontStyle: el.italic ? FontStyle.italic : FontStyle.normal,
            ),
          ),
          textDirection: TextDirection.ltr,
          textAlign: switch (el.alignment) {
            TextAlignment.left => TextAlign.left,
            TextAlignment.center => TextAlign.center,
            TextAlignment.right => TextAlign.right,
          },
          maxLines: el.maxLines,
        )..layout(
          minWidth: math.max(10, rect.width),
          maxWidth: math.max(10, rect.width),
        );
        textPainter.paint(canvas, rect.topLeft);

      case BarcodeElement():
        final resolved = _variableEngine.evaluate(
          el.data,
          fields: fields,
          computedFields: _effective.baseTemplate.computedFields,
          counterValues: previewCounters,
        );
        _paintVectorBarcode(canvas, el, rect, resolved);

      case ShapeElement():
        final strokePx = math.max(
          1.0,
          el.strokeWidthUm * _pxPerUmAt100 * _zoom,
        );
        final paint = Paint()
          ..color = Colors.black
          ..strokeWidth = strokePx
          ..style = el.filled ? PaintingStyle.fill : PaintingStyle.stroke;
        switch (el.shapeKind) {
          case ShapeKind.rectangle:
            final radius = el.cornerRadiusUm * _pxPerUmAt100 * _zoom;
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(radius)),
              paint,
            );
          case ShapeKind.line:
            canvas.drawRect(rect, Paint()..color = Colors.black);
          case ShapeKind.ellipse:
            canvas.drawOval(rect, paint);
        }

      case ImageElement():
        final decoded = _imageCache.getOrDecode(el.base64Data, () {
          if (attached) markNeedsPaint();
        });
        if (decoded != null) {
          paintImage(
            canvas: canvas,
            rect: rect,
            image: decoded,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          );
        } else {
          canvas.drawRect(
            rect,
            Paint()
              ..color = const Color(0xFFE2E8F0)
              ..style = PaintingStyle.fill,
          );
          canvas.drawRect(
            rect,
            Paint()
              ..color = const Color(0xFF64748B)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
          final labelTp = TextPainter(
            text: TextSpan(
              text: el.assetId.isEmpty ? 'Logo / Görsel' : el.assetId,
              style: const TextStyle(color: Color(0xFF475569), fontSize: 10),
            ),
            textDirection: TextDirection.ltr,
            maxLines: 2,
          )..layout(maxWidth: math.max(10, rect.width - 8));
          labelTp.paint(
            canvas,
            Offset(
              rect.left + (rect.width - labelTp.width) / 2,
              rect.top + (rect.height - labelTp.height) / 2,
            ),
          );
        }

      case TableElement():
        final strokePx = math.max(
          1.0,
          el.borderWidthUm * _pxPerUmAt100 * _zoom,
        );
        final borderPaint = Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokePx;
        canvas.drawRect(rect, borderPaint);
        if (el.rows > 0 && el.columns > 0) {
          final cellW = rect.width / el.columns;
          final cellH = rect.height / el.rows;
          for (var r = 1; r < el.rows; r++) {
            canvas.drawLine(
              Offset(rect.left, rect.top + r * cellH),
              Offset(rect.right, rect.top + r * cellH),
              borderPaint,
            );
          }
          for (var c = 1; c < el.columns; c++) {
            canvas.drawLine(
              Offset(rect.left + c * cellW, rect.top),
              Offset(rect.left + c * cellW, rect.bottom),
              borderPaint,
            );
          }

          // Render live evaluated cell text inside each cell
          final fontPx =
              DotConverter.ptToUm(el.fontSizePt) * _pxPerUmAt100 * _zoom;
          final cellPad = math.max(2.0, strokePx + 1.5);
          for (var r = 0; r < el.rows && r < el.cellData.length; r++) {
            for (var c = 0; c < el.columns && c < el.cellData[r].length; c++) {
              final raw = el.cellData[r][c];
              if (raw.isEmpty) continue;
              final resolved = _variableEngine.evaluate(
                raw,
                fields: fields,
                computedFields: _effective.baseTemplate.computedFields,
                counterValues: previewCounters,
              );
              final cellRect = Rect.fromLTWH(
                rect.left + c * cellW + cellPad,
                rect.top + r * cellH + cellPad,
                math.max(4, cellW - cellPad * 2),
                math.max(4, cellH - cellPad * 2),
              );
              canvas.save();
              canvas.clipRect(cellRect);
              final tp = TextPainter(
                text: TextSpan(
                  text: resolved.isEmpty ? raw : resolved,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    color: Colors.black,
                    fontSize: fontPx.clamp(4.0, 120.0),
                  ),
                ),
                textDirection: TextDirection.ltr,
                maxLines: 2,
              )..layout(maxWidth: cellRect.width);
              tp.paint(canvas, cellRect.topLeft);
              canvas.restore();
            }
          }
        }
    }

    if (!el.printable) {
      canvas.restore();
      _drawDashedRect(
        canvas,
        rect,
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    canvas.restore();
  }

  void _drawDashedRect(Canvas canvas, Rect rect, Paint paint) {
    const dash = 5.0;
    const gap = 3.5;
    void drawEdge(Offset start, Offset end) {
      final total = (end - start).distance;
      if (total <= 0) return;
      final dir = (end - start) / total;
      var d = 0.0;
      while (d < total) {
        final segEnd = math.min(d + dash, total);
        canvas.drawLine(start + dir * d, start + dir * segEnd, paint);
        d += dash + gap;
      }
    }

    drawEdge(rect.topLeft, rect.topRight);
    drawEdge(rect.topRight, rect.bottomRight);
    drawEdge(rect.bottomRight, rect.bottomLeft);
    drawEdge(rect.bottomLeft, rect.topLeft);
  }

  void _paintVectorBarcode(
    Canvas canvas,
    BarcodeElement el,
    Rect rect,
    String data,
  ) {
    final safeData = data.isEmpty ? '123456789012' : data;
    final bc.Barcode barcode = switch (el.symbology) {
      BarcodeSymbology.code128 => bc.Barcode.code128(),
      BarcodeSymbology.gs1128 => bc.Barcode.gs128(),
      BarcodeSymbology.ean13 => bc.Barcode.ean13(),
      BarcodeSymbology.qrCode => bc.Barcode.qrCode(),
      BarcodeSymbology.dataMatrix => bc.Barcode.dataMatrix(),
      BarcodeSymbology.pdf417 => bc.Barcode.pdf417(),
      BarcodeSymbology.code39 => bc.Barcode.code39(),
      BarcodeSymbology.itf => bc.Barcode.itf(),
    };

    try {
      final prepared = el.symbology == BarcodeSymbology.ean13
          ? safeData
                .replaceAll(RegExp(r'\D'), '')
                .padRight(12, '0')
                .substring(0, 12)
          : safeData;
      final drawHri = el.showHumanReadable && !el.symbology.is2D;
      final hriPt = el.humanReadableFontSizePt ?? 8.0;
      final hriFontPx =
          (DotConverter.ptToUm(hriPt) * _pxPerUmAt100 * _zoom).clamp(5.0, 96.0);
      final hriReservedPx = drawHri
          ? math.min(rect.height * 0.45, hriFontPx * 1.35 + 2.0)
          : 0.0;
      final barHeightPx = math.max(12.0, rect.height - hriReservedPx);

      final ops = barcode.make(
        prepared,
        width: math.max(20, rect.width),
        height: barHeightPx,
        drawText: false,
      );
      final barPaint = Paint()..color = Colors.black;
      for (final op in ops) {
        if (op is bc.BarcodeBar && op.black) {
          canvas.drawRect(
            Rect.fromLTWH(
              rect.left + op.left,
              rect.top + op.top,
              op.width,
              op.height,
            ),
            barPaint,
          );
        }
      }

      if (drawHri) {
        final hriText = el.symbology == BarcodeSymbology.ean13
            ? prepared
            : safeData;
        final tp = TextPainter(
          text: TextSpan(
            text: hriText,
            style: TextStyle(
              fontFamily: 'Roboto',
              color: Colors.black,
              fontSize: hriFontPx,
              fontWeight: el.humanReadableBold
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
          textDirection: TextDirection.ltr,
          textAlign: switch (el.humanReadableAlignment) {
            TextAlignment.left => TextAlign.left,
            TextAlignment.center => TextAlign.center,
            TextAlignment.right => TextAlign.right,
          },
          maxLines: 1,
          ellipsis: '…',
        )..layout(minWidth: rect.width, maxWidth: math.max(10, rect.width));
        tp.paint(canvas, Offset(rect.left, rect.top + barHeightPx + 1.5));
      }
    } on Object {
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFFEF4444)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  void _paintRulers(Canvas canvas, Offset origin, double scale) {
    final bgPaint = Paint()..color = const Color(0xFF0F172A);
    final tickPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 1.0;

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, _rulerThickness), bgPaint);
    canvas.drawRect(Rect.fromLTWH(0, 0, _rulerThickness, size.height), bgPaint);

    final mmPx = 1000 * scale;
    final stepMm = mmPx < 3 ? 20 : (mmPx < 6 ? 10 : 5);
    final media = _effective.baseTemplate.media;
    final maxXMm = (media.widthUm / 1000).ceil() + 20;
    final maxYMm = (media.heightUm / 1000).ceil() + 20;

    for (var mm = 0; mm <= maxXMm; mm += stepMm) {
      final x = origin.dx + mm * mmPx;
      if (x < _rulerThickness || x > size.width) continue;
      canvas.drawLine(
        Offset(x, _rulerThickness - 7),
        Offset(x, _rulerThickness),
        tickPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '$mm',
          style: const TextStyle(
            fontFamily: 'Roboto',
            color: Color(0xFF94A3B8),
            fontSize: 9,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x + 2, 2));
    }

    for (var mm = 0; mm <= maxYMm; mm += stepMm) {
      final y = origin.dy + mm * mmPx;
      if (y < _rulerThickness || y > size.height) continue;
      canvas.drawLine(
        Offset(_rulerThickness - 7, y),
        Offset(_rulerThickness, y),
        tickPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '$mm',
          style: const TextStyle(
            fontFamily: 'Roboto',
            color: Color(0xFF94A3B8),
            fontSize: 9,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y + 2));
    }
  }
}
