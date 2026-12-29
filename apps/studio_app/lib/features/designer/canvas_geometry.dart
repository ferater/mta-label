/// Pure-Dart 2D canvas geometry helpers: 8-direction resize, smart object-to-object
/// snap guides, and single/multi-element alignment & distribution.
///
/// Kept completely widget-free so every geometric invariant is unit-tested cleanly.
library;

import 'dart:math' as math;

import 'package:mta_label_domain/mta_label_domain.dart';

/// Eight resize handle anchors around an element's bounding box.
enum ResizeHandle { nw, n, ne, e, se, s, sw, w }

/// Alignment and distribution operations supported in the 2D Designer toolbar.
enum AlignmentAction {
  left,
  centerH,
  right,
  top,
  centerV,
  bottom,
  distributeH,
  distributeV,
}

/// Immutable micrometer bounding box for a label element.
class ElementBounds {
  const ElementBounds({
    required this.xUm,
    required this.yUm,
    required this.widthUm,
    required this.heightUm,
  });

  factory ElementBounds.fromElement(LabelElement el) => ElementBounds(
    xUm: el.xUm,
    yUm: el.yUm,
    widthUm: el.widthUm,
    heightUm: el.heightUm,
  );

  final int xUm;
  final int yUm;
  final int widthUm;
  final int heightUm;

  int get left => xUm;
  int get right => xUm + widthUm;
  int get top => yUm;
  int get bottom => yUm + heightUm;
  int get centerX => xUm + (widthUm ~/ 2);
  int get centerY => yUm + (heightUm ~/ 2);

  ElementBounds translate(int dxUm, int dyUm) => ElementBounds(
    xUm: xUm + dxUm,
    yUm: yUm + dyUm,
    widthUm: widthUm,
    heightUm: heightUm,
  );

  bool intersects(ElementBounds other) =>
      left < other.right &&
      right > other.left &&
      top < other.bottom &&
      bottom > other.top;

  Map<String, Object?> toPropertyChanges() => {
    ElementPropertyKeys.xUm: xUm,
    ElementPropertyKeys.yUm: yUm,
    ElementPropertyKeys.widthUm: widthUm,
    ElementPropertyKeys.heightUm: heightUm,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ElementBounds &&
          xUm == other.xUm &&
          yUm == other.yUm &&
          widthUm == other.widthUm &&
          heightUm == other.heightUm;

  @override
  int get hashCode => Object.hash(xUm, yUm, widthUm, heightUm);

  @override
  String toString() => 'ElementBounds($xUm, $yUm, ${widthUm}x$heightUm)';
}

/// Result of computing magnetic snap adjustments and active visual guide lines.
class SmartSnapResult {
  const SmartSnapResult({
    required this.snappedDxUm,
    required this.snappedDyUm,
    required this.verticalGuidesUm,
    required this.horizontalGuidesUm,
  });

  final int snappedDxUm;
  final int snappedDyUm;
  final List<int> verticalGuidesUm;
  final List<int> horizontalGuidesUm;
}

/// Snaps a coordinate to [gridUm] if positive.
int snapToGrid(int valueUm, int gridUm) {
  if (gridUm <= 0) return valueUm;
  return (valueUm / gridUm).round() * gridUm;
}

/// Computes the union bounding box enclosing all [items].
ElementBounds unionBounds(Iterable<ElementBounds> items) {
  final list = items.toList(growable: false);
  if (list.isEmpty) {
    return const ElementBounds(xUm: 0, yUm: 0, widthUm: 0, heightUm: 0);
  }
  var minX = list.first.left;
  var minY = list.first.top;
  var maxX = list.first.right;
  var maxY = list.first.bottom;
  for (final b in list.skip(1)) {
    if (b.left < minX) minX = b.left;
    if (b.top < minY) minY = b.top;
    if (b.right > maxX) maxX = b.right;
    if (b.bottom > maxY) maxY = b.bottom;
  }
  return ElementBounds(
    xUm: minX,
    yUm: minY,
    widthUm: maxX - minX,
    heightUm: maxY - minY,
  );
}

/// Computes new immutable [ElementBounds] when dragging any of the 8 [ResizeHandle]s.
///
/// Supports arbitrary clockwise [rotationDegrees] (`0°–359°`) by projecting the
/// world drag delta `(dxUm, dyUm)` into the element's rotated local axes and
/// updating the unrotated box center so the opposite edge/corner remains pinned
/// in world coordinates with zero drift.
///
/// Guarantees positive dimensions (`>= minSizeUm`) without flipping edges.
ElementBounds computeResizedBounds({
  required ElementBounds original,
  required ResizeHandle handle,
  required int dxUm,
  required int dyUm,
  required int snapGridUm,
  double rotationDegrees = 0.0,
  int minSizeUm = 2000,
}) {
  final movesWest =
      handle == ResizeHandle.nw ||
      handle == ResizeHandle.w ||
      handle == ResizeHandle.sw;
  final movesEast =
      handle == ResizeHandle.ne ||
      handle == ResizeHandle.e ||
      handle == ResizeHandle.se;
  final movesNorth =
      handle == ResizeHandle.nw ||
      handle == ResizeHandle.n ||
      handle == ResizeHandle.ne;
  final movesSouth =
      handle == ResizeHandle.sw ||
      handle == ResizeHandle.s ||
      handle == ResizeHandle.se;

  final normDeg = LabelRotation.normalizeDegrees(rotationDegrees);
  if (normDeg == 0.0) {
    var left = original.left;
    var right = original.right;
    var top = original.top;
    var bottom = original.bottom;

    if (movesWest) {
      final snapped = snapToGrid(original.left + dxUm, snapGridUm);
      left = math.min(snapped, right - minSizeUm);
    }
    if (movesEast) {
      final snapped = snapToGrid(original.right + dxUm, snapGridUm);
      right = math.max(snapped, left + minSizeUm);
    }
    if (movesNorth) {
      final snapped = snapToGrid(original.top + dyUm, snapGridUm);
      top = math.min(snapped, bottom - minSizeUm);
    }
    if (movesSouth) {
      final snapped = snapToGrid(original.bottom + dyUm, snapGridUm);
      bottom = math.max(snapped, top + minSizeUm);
    }

    return ElementBounds(
      xUm: left,
      yUm: top,
      widthUm: right - left,
      heightUm: bottom - top,
    );
  }

  // Rotated resize: project world drag into local axes & pin opposite anchor!
  final rad = normDeg * math.pi / 180.0;
  final cosA = math.cos(rad);
  final sinA = math.sin(rad);

  final localDxRaw = dxUm * cosA + dyUm * sinA;
  final localDyRaw = -dxUm * sinA + dyUm * cosA;
  final localDx = snapGridUm > 0
      ? snapToGrid(localDxRaw.round(), snapGridUm).toDouble()
      : localDxRaw;
  final localDy = snapGridUm > 0
      ? snapToGrid(localDyRaw.round(), snapGridUm).toDouble()
      : localDyRaw;

  final halfW = original.widthUm / 2.0;
  final halfH = original.heightUm / 2.0;
  var l1 = -halfW;
  var r1 = halfW;
  var t1 = -halfH;
  var b1 = halfH;

  if (movesWest) {
    l1 = math.min(-halfW + localDx, r1 - minSizeUm);
  }
  if (movesEast) {
    r1 = math.max(halfW + localDx, l1 + minSizeUm);
  }
  if (movesNorth) {
    t1 = math.min(-halfH + localDy, b1 - minSizeUm);
  }
  if (movesSouth) {
    b1 = math.max(halfH + localDy, t1 + minSizeUm);
  }

  final newW = math.max(minSizeUm, (r1 - l1).round());
  final newH = math.max(minSizeUm, (b1 - t1).round());

  // Recompute local shift from rounded integer dimensions to keep anchor exact
  final dcx = movesWest && !movesEast
      ? halfW - newW / 2.0
      : (movesEast && !movesWest ? -halfW + newW / 2.0 : (l1 + r1) / 2.0);
  final dcy = movesNorth && !movesSouth
      ? halfH - newH / 2.0
      : (movesSouth && !movesNorth ? -halfH + newH / 2.0 : (t1 + b1) / 2.0);

  final c0x = original.xUm + halfW;
  final c0y = original.yUm + halfH;
  final c1x = c0x + dcx * cosA - dcy * sinA;
  final c1y = c0y + dcx * sinA + dcy * cosA;

  return ElementBounds(
    xUm: (c1x - newW / 2.0).round(),
    yUm: (c1y - newH / 2.0).round(),
    widthUm: newW,
    heightUm: newH,
  );
}

/// Computes element-to-element and label-center magnetic snapping for a dragged
/// bounding box [originalMoving] displaced by `(rawDxUm, rawDyUm)`.
SmartSnapResult computeSmartSnap({
  required ElementBounds originalMoving,
  required int rawDxUm,
  required int rawDyUm,
  required List<ElementBounds> otherElements,
  required int labelWidthUm,
  required int labelHeightUm,
  required int snapGridUm,
  int thresholdUm = 1200,
}) {
  final baseX = snapToGrid(originalMoving.left + rawDxUm, snapGridUm);
  final baseY = snapToGrid(originalMoving.top + rawDyUm, snapGridUm);
  final candidate = ElementBounds(
    xUm: baseX,
    yUm: baseY,
    widthUm: originalMoving.widthUm,
    heightUm: originalMoving.heightUm,
  );

  // Target X anchors: label edges + label center + every other element's left/center/right
  final targetXs = <int>{
    0,
    labelWidthUm ~/ 2,
    labelWidthUm,
    for (final o in otherElements) ...[o.left, o.centerX, o.right],
  };

  // Target Y anchors: label edges + label center + every other element's top/center/bottom
  final targetYs = <int>{
    0,
    labelHeightUm ~/ 2,
    labelHeightUm,
    for (final o in otherElements) ...[o.top, o.centerY, o.bottom],
  };

  final movingXs = [candidate.left, candidate.centerX, candidate.right];
  final movingYs = [candidate.top, candidate.centerY, candidate.bottom];

  var bestXShift = 0;
  var bestXDist = thresholdUm + 1;
  for (final mx in movingXs) {
    for (final tx in targetXs) {
      final dist = (tx - mx).abs();
      if (dist <= thresholdUm && dist < bestXDist) {
        bestXDist = dist;
        bestXShift = tx - mx;
      }
    }
  }

  var bestYShift = 0;
  var bestYDist = thresholdUm + 1;
  for (final my in movingYs) {
    for (final ty in targetYs) {
      final dist = (ty - my).abs();
      if (dist <= thresholdUm && dist < bestYDist) {
        bestYDist = dist;
        bestYShift = ty - my;
      }
    }
  }

  final finalBounds = candidate.translate(bestXShift, bestYShift);
  final activeVGuides = <int>[
    for (final mx in [finalBounds.left, finalBounds.centerX, finalBounds.right])
      if (targetXs.contains(mx)) mx,
  ];
  final activeHGuides = <int>[
    for (final my in [finalBounds.top, finalBounds.centerY, finalBounds.bottom])
      if (targetYs.contains(my)) my,
  ];

  return SmartSnapResult(
    snappedDxUm: finalBounds.left - originalMoving.left,
    snappedDyUm: finalBounds.top - originalMoving.top,
    verticalGuidesUm: activeVGuides.toSet().toList(growable: false),
    horizontalGuidesUm: activeHGuides.toSet().toList(growable: false),
  );
}

/// Result of computing optimal zoom and pan offset to fit a label inside a viewport.
class ViewportFitResult {
  const ViewportFitResult({
    required this.zoom,
    required this.panOffsetX,
    required this.panOffsetY,
  });

  final double zoom;
  final double panOffsetX;
  final double panOffsetY;
}

/// Computes optimal zoom and pan offset so the full label fits cleanly inside
/// the available viewport area (accounting for millimeter rulers and margin).
ViewportFitResult computeFitToViewport({
  required double viewportWidthPx,
  required double viewportHeightPx,
  required int labelWidthUm,
  required int labelHeightUm,
  double rulerThicknessPx = 22.0,
  double paddingPx = 48.0,
  double pxPerUmAt100 = 0.004,
}) {
  final availW = math.max(80.0, viewportWidthPx - rulerThicknessPx - paddingPx * 2);
  final availH = math.max(80.0, viewportHeightPx - rulerThicknessPx - paddingPx * 2);
  final baseLabelW = math.max(1.0, labelWidthUm * pxPerUmAt100);
  final baseLabelH = math.max(1.0, labelHeightUm * pxPerUmAt100);

  final zoom = math.min(availW / baseLabelW, availH / baseLabelH).clamp(0.25, 8.0);
  // Shift right & down by half ruler thickness so label is dead-center in usable area
  return ViewportFitResult(
    zoom: zoom,
    panOffsetX: rulerThicknessPx / 2.0,
    panOffsetY: rulerThicknessPx / 2.0,
  );
}

/// Computes target [ElementBounds] for an alignment or distribution action.
///
/// - 1 element selected: aligns relative to [media] bounds (`0..widthUm`, `0..heightUm`).
/// - 2+ elements selected: aligns all other unlocked elements to [anchorElementId]
///   (the **last-selected** element), keeping the anchor element stationary!
/// - 3+ elements selected: `distributeH` / `distributeV` spaces gaps evenly.
Map<String, ElementBounds> computeAlignmentChanges({
  required List<LabelElement> selected,
  required AlignmentAction action,
  required MediaSpec media,
  String? anchorElementId,
}) {
  if (selected.isEmpty) return const {};

  // Locate explicit anchor (last-selected element) when 2+ elements are selected
  LabelElement? anchor;
  if (selected.length >= 2 && anchorElementId != null) {
    for (final el in selected) {
      if (el.id == anchorElementId) {
        anchor = el;
        break;
      }
    }
  }

  final unlocked = selected.where((e) => !e.locked).toList(growable: false);
  if (unlocked.isEmpty) return const {};

  if (action == AlignmentAction.distributeH) {
    if (unlocked.length < 3) return const {};
    final sorted = List<LabelElement>.from(unlocked)
      ..sort((a, b) => a.xUm.compareTo(b.xUm));
    final firstLeft = sorted.first.xUm;
    final lastRight = sorted.last.xUm + sorted.last.widthUm;
    final totalElemWidth = sorted.fold<int>(0, (sum, e) => sum + e.widthUm);
    final gap = (lastRight - firstLeft - totalElemWidth) / (sorted.length - 1);

    final out = <String, ElementBounds>{};
    var cursor = firstLeft.toDouble();
    for (final el in sorted) {
      out[el.id] = ElementBounds(
        xUm: cursor.round(),
        yUm: el.yUm,
        widthUm: el.widthUm,
        heightUm: el.heightUm,
      );
      cursor += el.widthUm + gap;
    }
    return out;
  }

  if (action == AlignmentAction.distributeV) {
    if (unlocked.length < 3) return const {};
    final sorted = List<LabelElement>.from(unlocked)
      ..sort((a, b) => a.yUm.compareTo(b.yUm));
    final firstTop = sorted.first.yUm;
    final lastBottom = sorted.last.yUm + sorted.last.heightUm;
    final totalElemHeight = sorted.fold<int>(0, (sum, e) => sum + e.heightUm);
    final gap =
        (lastBottom - firstTop - totalElemHeight) / (sorted.length - 1);

    final out = <String, ElementBounds>{};
    var cursor = firstTop.toDouble();
    for (final el in sorted) {
      out[el.id] = ElementBounds(
        xUm: el.xUm,
        yUm: cursor.round(),
        widthUm: el.widthUm,
        heightUm: el.heightUm,
      );
      cursor += el.heightUm + gap;
    }
    return out;
  }

  final refBounds = selected.length == 1
      ? ElementBounds(
          xUm: 0,
          yUm: 0,
          widthUm: media.widthUm,
          heightUm: media.heightUm,
        )
      : (anchor != null
            ? ElementBounds.fromElement(anchor)
            : unionBounds(selected.map(ElementBounds.fromElement)));

  final out = <String, ElementBounds>{};
  for (final el in unlocked) {
    // Key-object rule: the last-selected anchor element NEVER moves!
    if (anchor != null && el.id == anchor.id) continue;

    var nextX = el.xUm;
    var nextY = el.yUm;
    switch (action) {
      case AlignmentAction.left:
        nextX = refBounds.left;
      case AlignmentAction.centerH:
        nextX = refBounds.centerX - (el.widthUm ~/ 2);
      case AlignmentAction.right:
        nextX = refBounds.right - el.widthUm;
      case AlignmentAction.top:
        nextY = refBounds.top;
      case AlignmentAction.centerV:
        nextY = refBounds.centerY - (el.heightUm ~/ 2);
      case AlignmentAction.bottom:
        nextY = refBounds.bottom - el.heightUm;
      case AlignmentAction.distributeH || AlignmentAction.distributeV:
        break;
    }
    if (nextX != el.xUm || nextY != el.yUm) {
      out[el.id] = ElementBounds(
        xUm: nextX,
        yUm: nextY,
        widthUm: el.widthUm,
        heightUm: el.heightUm,
      );
    }
  }
  return out;
}

/// Rotates a 2D point `(px, py)` clockwise around `(cx, cy)` by [degrees].
({double x, double y}) rotatePointAroundCenter({
  required double px,
  required double py,
  required double cx,
  required double cy,
  required double degrees,
}) {
  final norm = LabelRotation.normalizeDegrees(degrees);
  if (norm == 0.0) return (x: px, y: py);
  final rad = norm * math.pi / 180.0;
  final cosA = math.cos(rad);
  final sinA = math.sin(rad);
  final dx = px - cx;
  final dy = py - cy;
  return (
    x: cx + dx * cosA - dy * sinA,
    y: cy + dx * sinA + dy * cosA,
  );
}

/// Pure hit-test for a single element in logical canvas pixels.
///
/// - Reverse-rotates `(pointX, pointY)` by `-element.rotationDegrees` so rotated
///   elements hit-test accurately at any angle `0°–359°`.
/// - Hollow `ShapeElement`s (`!filled`, rectangle or ellipse) ONLY match clicks
///   along their border band (`±borderSlopPx`), NEVER their empty interior!
/// - `ShapeKind.line` matches with a generous `±6 px` slop.
bool hitTestElementPx({
  required LabelElement element,
  required double leftPx,
  required double topPx,
  required double widthPx,
  required double heightPx,
  required double pointX,
  required double pointY,
  double strokeWidthPx = 1.0,
  double borderSlopPx = 8.0,
}) {
  final cx = leftPx + widthPx / 2.0;
  final cy = topPx + heightPx / 2.0;
  final local = rotatePointAroundCenter(
    px: pointX,
    py: pointY,
    cx: cx,
    cy: cy,
    degrees: -element.rotationDegrees,
  );
  final lx = local.x;
  final ly = local.y;
  final rightPx = leftPx + widthPx;
  final bottomPx = topPx + heightPx;

  if (element is ShapeElement) {
    final slop = math.max(borderSlopPx, strokeWidthPx / 2.0 + 3.0);
    switch (element.shapeKind) {
      case ShapeKind.line:
        final lineSlop = math.max(6.0, strokeWidthPx / 2.0 + 3.0);
        return lx >= leftPx - lineSlop &&
            lx <= rightPx + lineSlop &&
            ly >= topPx - lineSlop &&
            ly <= bottomPx + lineSlop;

      case ShapeKind.rectangle:
        if (element.filled) {
          return lx >= leftPx &&
              lx <= rightPx &&
              ly >= topPx &&
              ly <= bottomPx;
        }
        final inOuter =
            lx >= leftPx - slop &&
            lx <= rightPx + slop &&
            ly >= topPx - slop &&
            ly <= bottomPx + slop;
        if (!inOuter) return false;
        final innerLeft = leftPx + slop;
        final innerRight = rightPx - slop;
        final innerTop = topPx + slop;
        final innerBottom = bottomPx - slop;
        // If hollow interior exists, clicking strictly inside it MUST NOT hit!
        if (innerLeft < innerRight && innerTop < innerBottom) {
          final inEmptyInterior =
              lx > innerLeft &&
              lx < innerRight &&
              ly > innerTop &&
              ly < innerBottom;
          if (inEmptyInterior) return false;
        }
        return true;

      case ShapeKind.ellipse:
        final rx = math.max(1.0, widthPx / 2.0);
        final ry = math.max(1.0, heightPx / 2.0);
        final dx = lx - cx;
        final dy = ly - cy;
        if (element.filled) {
          return (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry) <= 1.0;
        }
        final outerRx = rx + slop;
        final outerRy = ry + slop;
        final inOuter =
            (dx * dx) / (outerRx * outerRx) +
                (dy * dy) / (outerRy * outerRy) <=
            1.0;
        if (!inOuter) return false;
        if (rx > slop && ry > slop) {
          final innerRx = rx - slop;
          final innerRy = ry - slop;
          final inInterior =
              (dx * dx) / (innerRx * innerRx) +
                  (dy * dy) / (innerRy * innerRy) <
              1.0;
          if (inInterior) return false;
        }
        return true;
    }
  }

  return lx >= leftPx && lx <= rightPx && ly >= topPx && ly <= bottomPx;
}

/// Whether a marquee drag rectangle [marqueeUm] should select [element].
///
/// A hollow frame (`ShapeElement` with `!filled`) is NOT selected when the
/// marquee drag lies strictly inside its empty interior — only when the marquee
/// crosses a border edge or encloses the frame.
bool marqueeIntersectsElementUm({
  required LabelElement element,
  required ElementBounds marqueeUm,
}) {
  final elBounds = ElementBounds.fromElement(element);
  if (!elBounds.intersects(marqueeUm)) return false;

  if (element is ShapeElement &&
      !element.filled &&
      element.shapeKind != ShapeKind.line) {
    final margin = math.max(element.strokeWidthUm, 1000);
    final innerLeft = elBounds.left + margin;
    final innerRight = elBounds.right - margin;
    final innerTop = elBounds.top + margin;
    final innerBottom = elBounds.bottom - margin;
    if (innerLeft < innerRight && innerTop < innerBottom) {
      final strictlyInsideEmptyCenter =
          marqueeUm.left > innerLeft &&
          marqueeUm.right < innerRight &&
          marqueeUm.top > innerTop &&
          marqueeUm.bottom < innerBottom;
      if (strictlyInsideEmptyCenter) return false;
    }
  }
  return true;
}

/// Computes clockwise rotation angle (`0°–359°`) from element center `(centerX, centerY)`
/// to pointer `(pointerX, pointerY)`, assuming the rotation knob sits at `0°` (top).
double computeRotationAngleDegrees({
  required double centerX,
  required double centerY,
  required double pointerX,
  required double pointerY,
  bool snapTo15Deg = false,
}) {
  final rad = math.atan2(pointerY - centerY, pointerX - centerX);
  final raw = LabelRotation.normalizeDegrees(rad * 180.0 / math.pi + 90.0);
  if (snapTo15Deg) {
    return ((raw / 15.0).round() * 15.0) % 360.0;
  }
  return (raw.round() % 360).toDouble();
}

/// Finds a non-overlapping `(xUm, yUm)` placement inside [media] for a newly
/// clicked palette item of size `(itemWidthUm × itemHeightUm)`.
///
/// - Ignores hidden elements and hollow frames (`ShapeElement` with `!filled`
///   and non-line kind) so items can be placed cleanly inside a label border.
/// - Scans top-to-bottom, left-to-right; returns the first zero-overlap spot.
/// - If the label is completely packed, returns the spot with minimum total
///   overlap area so the new element is as clear as possible.
({int xUm, int yUm}) findEmptyPlacement({
  required MediaSpec media,
  required Iterable<LabelElement> existingElements,
  required int itemWidthUm,
  required int itemHeightUm,
  int snapGridUm = 1000,
  int marginUm = 4000,
  int paddingUm = 2000,
}) {
  final obstacles = <ElementBounds>[];
  for (final el in existingElements) {
    if (!el.visible) continue;
    if (el is ShapeElement &&
        !el.filled &&
        el.shapeKind != ShapeKind.line) {
      // Hollow frame borders enclose the label; do not treat interior as occupied.
      continue;
    }
    obstacles.add(
      ElementBounds(
        xUm: el.xUm - paddingUm,
        yUm: el.yUm - paddingUm,
        widthUm: el.widthUm + paddingUm * 2,
        heightUm: el.heightUm + paddingUm * 2,
      ),
    );
  }

  final maxX = math.max(0, media.widthUm - itemWidthUm - marginUm);
  final maxY = math.max(0, media.heightUm - itemHeightUm - marginUm);
  final minX = math.min(marginUm, maxX);
  final minY = math.min(marginUm, maxY);

  final step = math.max(2000, snapGridUm > 0 ? snapGridUm : 2000);
  final maxBoundX = math.max(0, media.widthUm - itemWidthUm);
  final maxBoundY = math.max(0, media.heightUm - itemHeightUm);
  final xs = <int>[];
  for (var x = minX; x <= maxX; x += step) {
    xs.add(
      snapGridUm > 0
          ? snapToGrid(x, snapGridUm).clamp(0, maxBoundX).toInt()
          : x,
    );
  }
  if (xs.isEmpty) xs.add(minX);

  final ys = <int>[];
  for (var y = minY; y <= maxY; y += step) {
    ys.add(
      snapGridUm > 0
          ? snapToGrid(y, snapGridUm).clamp(0, maxBoundY).toInt()
          : y,
    );
  }
  if (ys.isEmpty) ys.add(minY);

  int bestX = xs.first;
  int bestY = ys.first;
  int minOverlapArea = -1;

  for (final y in ys) {
    for (final x in xs) {
      final candidate = ElementBounds(
        xUm: x,
        yUm: y,
        widthUm: itemWidthUm,
        heightUm: itemHeightUm,
      );
      var overlapArea = 0;
      for (final obs in obstacles) {
        final ix = math.min<int>(candidate.right, obs.right) -
            math.max<int>(candidate.left, obs.left);
        final iy = math.min<int>(candidate.bottom, obs.bottom) -
            math.max<int>(candidate.top, obs.top);
        if (ix > 0 && iy > 0) {
          overlapArea += ix * iy;
        }
      }
      if (overlapArea == 0) {
        return (xUm: x, yUm: y);
      }
      if (minOverlapArea < 0 || overlapArea < minOverlapArea) {
        minOverlapArea = overlapArea;
        bestX = x;
        bestY = y;
      }
    }
  }

  return (xUm: bestX, yUm: bestY);
}
