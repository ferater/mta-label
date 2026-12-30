import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_studio_app/app/providers.dart';
import 'package:mta_studio_app/features/designer/canvas_geometry.dart';
import 'package:mta_studio_app/features/designer/designer_controller.dart';
import 'package:mta_studio_app/features/designer/designer_palette_layers_pane.dart';
import 'package:mta_studio_app/features/designer/table_inspector_section.dart';
import 'package:mta_studio_app/features/products/products_screen.dart';

void main() {
  group('computeResizedBounds (8 handles)', () {
    const orig = ElementBounds(
      xUm: 10000,
      yUm: 10000,
      widthUm: 20000,
      heightUm: 10000,
    );

    test('NW handle moves top-left while keeping bottom-right fixed', () {
      final res = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.nw,
        dxUm: -4000,
        dyUm: -3000,
        snapGridUm: 1000,
      );
      expect(res, equals(const ElementBounds(xUm: 6000, yUm: 7000, widthUm: 24000, heightUm: 13000)));
      expect(res.right, equals(orig.right));
      expect(res.bottom, equals(orig.bottom));
    });

    test('E and S handles resize single axes only', () {
      final east = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.e,
        dxUm: 5000,
        dyUm: 9999,
        snapGridUm: 1000,
      );
      expect(east, equals(const ElementBounds(xUm: 10000, yUm: 10000, widthUm: 25000, heightUm: 10000)));

      final south = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.s,
        dxUm: 9999,
        dyUm: 6000,
        snapGridUm: 1000,
      );
      expect(south, equals(const ElementBounds(xUm: 10000, yUm: 10000, widthUm: 20000, heightUm: 16000)));
    });

    test('clamps to minSizeUm without inverting edges', () {
      final res = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.nw,
        dxUm: 50000,
        dyUm: 50000,
        snapGridUm: 1000,
        minSizeUm: 2000,
      );
      expect(res.widthUm, equals(2000));
      expect(res.heightUm, equals(2000));
      expect(res.right, equals(orig.right));
      expect(res.bottom, equals(orig.bottom));
    });
  });

  group('computeSmartSnap (element-to-element & label center)', () {
    test('snaps moving element left edge to another element left edge', () {
      const moving = ElementBounds(xUm: 10000, yUm: 10000, widthUm: 20000, heightUm: 8000);
      const other = ElementBounds(xUm: 25000, yUm: 30000, widthUm: 15000, heightUm: 8000);

      // Drag dx=14400 -> left=24400 (600µm away from other.left=25000 -> snaps to 25000!)
      final snap = computeSmartSnap(
        originalMoving: moving,
        rawDxUm: 14400,
        rawDyUm: 0,
        otherElements: const [other],
        labelWidthUm: 80000,
        labelHeightUm: 80000,
        snapGridUm: 0,
        thresholdUm: 1200,
      );

      expect(moving.left + snap.snappedDxUm, equals(25000));
      expect(snap.verticalGuidesUm, contains(25000));
    });
  });

  group('computeAlignmentChanges', () {
    const media = MediaSpec(widthUm: 80000, heightUm: 80000);
    const e1 = TextElement(
      id: 'e1',
      name: 'E1',
      xUm: 5000,
      yUm: 5000,
      widthUm: 10000,
      heightUm: 8000,
      text: 'A',
    );
    const e2 = TextElement(
      id: 'e2',
      name: 'E2',
      xUm: 20000,
      yUm: 15000,
      widthUm: 10000,
      heightUm: 8000,
      text: 'B',
    );
    const e3 = TextElement(
      id: 'e3',
      name: 'E3',
      xUm: 65000,
      yUm: 25000,
      widthUm: 10000,
      heightUm: 8000,
      text: 'C',
    );

    test('centers a single element against label media', () {
      final changes = computeAlignmentChanges(
        selected: const [e1],
        action: AlignmentAction.centerH,
        media: media,
      );
      expect(changes['e1']?.xUm, equals(35000)); // (80000 - 10000) / 2
    });

    test('aligns earlier-selected elements to last-selected anchor without moving anchor', () {
      final changes = computeAlignmentChanges(
        selected: const [e1, e2],
        action: AlignmentAction.left,
        media: media,
        anchorElementId: 'e2',
      );
      // e2 is the last-selected anchor -> MUST NOT move!
      expect(changes.containsKey('e2'), isFalse);
      // e1 aligns its left edge to e2.xUm (20000)
      expect(changes['e1']?.xUm, equals(20000));
    });

    test('computeFitToViewport computes optimal zoom for viewport size', () {
      final fitSmall = computeFitToViewport(
        viewportWidthPx: 800,
        viewportHeightPx: 600,
        labelWidthUm: 80000,
        labelHeightUm: 80000,
      );
      // 80mm at 100% = 320px; available height = 600 - 22 - 96 = 482 -> zoom ~ 1.506
      expect(fitSmall.zoom, closeTo(482.0 / 320.0, 0.01));
      expect(fitSmall.panOffsetX, equals(11.0));
      expect(fitSmall.panOffsetY, equals(11.0));
    });

    test('distributes 3 elements evenly horizontally', () {
      // Total span 5000..75000 = 70000, elements = 30000, gap = 20000 each
      // Expected x: e1=5000, e2=35000, e3=65000
      final changes = computeAlignmentChanges(
        selected: const [e1, e2, e3],
        action: AlignmentAction.distributeH,
        media: media,
      );
      expect(changes['e1']?.xUm, equals(5000));
      expect(changes['e2']?.xUm, equals(35000));
      expect(changes['e3']?.xUm, equals(65000));
    });
  });

  group('DesignerController multi-select, Z-order, lock, hide & undo', () {
    test('supports additive selection, alignment undo, layer reorder, lock & hide', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      final initialIds = container.read(designerProvider).baseTemplate.elementOrder;
      expect(initialIds.length, greaterThanOrEqualTo(3));

      // Multi-select 2 elements with different X: el-title (idx 1) first, el-qr (last) LAST (anchor)
      final movingId = initialIds[1];
      final anchorId = initialIds.last;
      ctrl.selectElement(movingId);
      ctrl.selectElement(anchorId, additive: true);
      expect(container.read(designerProvider).selectedElementIds.length, equals(2));
      expect(container.read(designerProvider).anchorElementId, equals(anchorId));

      // Align right + undo: anchor MUST NOT move; movingId aligns its right edge to anchor!
      final anchorEl = container.read(designerProvider).baseTemplate.elements[anchorId]!;
      final movingOrig = container.read(designerProvider).baseTemplate.elements[movingId]!;
      ctrl.alignSelected(AlignmentAction.right);
      expect(
        container.read(designerProvider).baseTemplate.elements[anchorId]!.xUm,
        equals(anchorEl.xUm),
      );
      expect(
        container.read(designerProvider).baseTemplate.elements[movingId]!.xUm,
        equals(anchorEl.xUm + anchorEl.widthUm - movingOrig.widthUm),
      );
      expect(ctrl.canUndo, isTrue);
      ctrl.undo();
      expect(
        container.read(designerProvider).baseTemplate.elements[movingId]!.xUm,
        equals(movingOrig.xUm),
      );

      // Reorder Z-order
      final firstId = initialIds.first;
      ctrl.moveLayerToEdge(firstId, toFront: true);
      expect(container.read(designerProvider).baseTemplate.elementOrder.last, equals(firstId));

      // Lock & hide
      ctrl.toggleElementLock(firstId);
      expect(container.read(designerProvider).baseTemplate.elements[firstId]!.locked, isTrue);
      ctrl.toggleElementVisibility(firstId);
      expect(container.read(designerProvider).baseTemplate.elements[firstId]!.visible, isFalse);

      // Nudge & duplicate (single reversible Commands)
      final secondId = initialIds[1];
      ctrl.selectElement(secondId);
      final beforeX = container.read(designerProvider).baseTemplate.elements[secondId]!.xUm;
      ctrl.nudgeSelected(1000, -200);
      expect(
        container.read(designerProvider).baseTemplate.elements[secondId]!.xUm,
        equals(beforeX + 1000),
      );
      final countBeforeDup = container.read(designerProvider).baseTemplate.elements.length;
      ctrl.duplicateSelected();
      expect(
        container.read(designerProvider).baseTemplate.elements.length,
        equals(countBeforeDup + 1),
      );
      ctrl.undo();
      expect(
        container.read(designerProvider).baseTemplate.elements.length,
        equals(countBeforeDup),
      );
    });
  });

  group('Table matrix helpers (immutable)', () {
    test('resizes and updates cells without mutating original matrix', () {
      const original = [
        ['A', 'B'],
        ['C', 'D'],
      ];
      final grown = resizeTableMatrix(original, 3, 3);
      expect(grown.length, equals(3));
      expect(grown[0], equals(['A', 'B', '']));
      expect(grown[2], equals(['', '', '']));

      final updated = updateTableCell(grown, 2, 1, '{{lot}}');
      expect(updated[2][1], equals('{{lot}}'));
      expect(grown[2][1], equals(''));
    });
  });

  group('Palette drag-drop factory', () {
    test('creates every palette kind at dropped micrometer coordinates', () {
      for (final kind in PaletteItemKind.values) {
        final el = createPaletteElement(
          kind: kind,
          id: 'test_${kind.name}',
          xUm: 12000,
          yUm: 18000,
        );
        expect(el.xUm, equals(12000));
        expect(el.yUm, equals(18000));
        expect(el.widthUm, equals(kind.defaultWidthUm));
      }
    });
  });

  group('Hollow shape hit-testing, marquee & free rotation math', () {
    const hollowFrame = ShapeElement(
      id: 'frame-1',
      name: 'Çerçeve',
      xUm: 2000,
      yUm: 2000,
      widthUm: 96000,
      heightUm: 46000,
      shapeKind: ShapeKind.rectangle,
      strokeWidthUm: 400,
      filled: false,
    );

    const filledBox = ShapeElement(
      id: 'box-1',
      name: 'Dolu Kutu',
      xUm: 2000,
      yUm: 2000,
      widthUm: 40000,
      heightUm: 20000,
      shapeKind: ShapeKind.rectangle,
      filled: true,
    );

    test('hollow frame ignores interior clicks and hits ±8px around border', () {
      // Frame rect in px: left=10, top=10, width=300, height=150
      // Center (160, 85) is strictly inside empty interior -> MUST NOT hit!
      expect(
        hitTestElementPx(
          element: hollowFrame,
          leftPx: 10,
          topPx: 10,
          widthPx: 300,
          heightPx: 150,
          pointX: 160,
          pointY: 85,
        ),
        isFalse,
      );
      // Left border exact (10, 85) and 5px outside (5, 85) -> MUST hit!
      expect(
        hitTestElementPx(
          element: hollowFrame,
          leftPx: 10,
          topPx: 10,
          widthPx: 300,
          heightPx: 150,
          pointX: 10,
          pointY: 85,
        ),
        isTrue,
      );
      expect(
        hitTestElementPx(
          element: hollowFrame,
          leftPx: 10,
          topPx: 10,
          widthPx: 300,
          heightPx: 150,
          pointX: 5,
          pointY: 85,
        ),
        isTrue,
      );
      // Filled shape hits interior
      expect(
        hitTestElementPx(
          element: filledBox,
          leftPx: 10,
          topPx: 10,
          widthPx: 100,
          heightPx: 60,
          pointX: 60,
          pointY: 40,
        ),
        isTrue,
      );
    });

    test('marquee strictly inside hollow frame does not select frame', () {
      const insideMarquee = ElementBounds(
        xUm: 10000,
        yUm: 10000,
        widthUm: 30000,
        heightUm: 15000,
      );
      expect(
        marqueeIntersectsElementUm(
          element: hollowFrame,
          marqueeUm: insideMarquee,
        ),
        isFalse,
      );

      // Marquee crossing top-left border selects the frame
      const crossingMarquee = ElementBounds(
        xUm: 0,
        yUm: 0,
        widthUm: 10000,
        heightUm: 10000,
      );
      expect(
        marqueeIntersectsElementUm(
          element: hollowFrame,
          marqueeUm: crossingMarquee,
        ),
        isTrue,
      );
    });

    test('computeRotationAngleDegrees computes 0..359° and 15° Shift snap', () {
      expect(
        computeRotationAngleDegrees(
          centerX: 100,
          centerY: 100,
          pointerX: 100,
          pointerY: 50,
        ),
        equals(0.0),
      );
      expect(
        computeRotationAngleDegrees(
          centerX: 100,
          centerY: 100,
          pointerX: 150,
          pointerY: 100,
        ),
        equals(90.0),
      );
      expect(
        computeRotationAngleDegrees(
          centerX: 100,
          centerY: 100,
          pointerX: 100,
          pointerY: 150,
        ),
        equals(180.0),
      );
      expect(
        computeRotationAngleDegrees(
          centerX: 100,
          centerY: 100,
          pointerX: 50,
          pointerY: 100,
        ),
        equals(270.0),
      );
      // 41° snaps to 45° when Shift (snapTo15Deg) is active
      expect(
        computeRotationAngleDegrees(
          centerX: 100,
          centerY: 100,
          pointerX: 145,
          pointerY: 50,
          snapTo15Deg: true,
        ),
        equals(45.0),
      );
    });

    test('DesignerController updates variable default value with undo/redo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      ctrl.updateDefaultFieldValue('product_name', 'Çiğ Köfte 500g');
      expect(
        container
            .read(designerProvider)
            .baseTemplate
            .defaultFieldValues['product_name'],
        equals('Çiğ Köfte 500g'),
      );
      ctrl.undo();
      expect(
        container
            .read(designerProvider)
            .baseTemplate
            .defaultFieldValues
            .containsKey('product_name'),
        isFalse,
      );
    });
  });

  group('Rotated resize geometry (0°–359°, pinned opposite anchor)', () {
    const orig = ElementBounds(
      xUm: 10000,
      yUm: 10000,
      widthUm: 40000,
      heightUm: 10000,
    );

    ({double x, double y}) worldCorner(
      ElementBounds b,
      double localX,
      double localY,
      double deg,
    ) {
      final cx = b.xUm + b.widthUm / 2.0;
      final cy = b.yUm + b.heightUm / 2.0;
      return rotatePointAroundCenter(
        px: cx + localX,
        py: cy + localY,
        cx: cx,
        cy: cy,
        degrees: deg,
      );
    }

    test('90° rotated E handle dragged down expands width and pins top (West) edge', () {
      final origWestWorld = worldCorner(orig, -orig.widthUm / 2.0, 0, 90.0);

      final resized = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.e,
        dxUm: 0,
        dyUm: 10000,
        snapGridUm: 1000,
        rotationDegrees: 90.0,
      );

      expect(resized.widthUm, equals(50000));
      expect(resized.heightUm, equals(10000));

      final newWestWorld = worldCorner(
        resized,
        -resized.widthUm / 2.0,
        0,
        90.0,
      );
      expect(newWestWorld.x, closeTo(origWestWorld.x, 1.5));
      expect(newWestWorld.y, closeTo(origWestWorld.y, 1.5));

      final newEastWorld = worldCorner(
        resized,
        resized.widthUm / 2.0,
        0,
        90.0,
      );
      final origEastWorld = worldCorner(orig, orig.widthUm / 2.0, 0, 90.0);
      expect(newEastWorld.x, closeTo(origEastWorld.x, 1.5));
      expect(newEastWorld.y, closeTo(origEastWorld.y + 10000, 1.5));
    });

    test('45° rotated SE corner pins NW corner in world coordinates', () {
      final origNw = worldCorner(
        orig,
        -orig.widthUm / 2.0,
        -orig.heightUm / 2.0,
        45.0,
      );

      final resized = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.se,
        dxUm: 7071,
        dyUm: 14142,
        snapGridUm: 0,
        rotationDegrees: 45.0,
      );

      expect(resized.widthUm, greaterThan(orig.widthUm));
      expect(resized.heightUm, greaterThan(orig.heightUm));

      final newNw = worldCorner(
        resized,
        -resized.widthUm / 2.0,
        -resized.heightUm / 2.0,
        45.0,
      );
      expect(newNw.x, closeTo(origNw.x, 2.0));
      expect(newNw.y, closeTo(origNw.y, 2.0));
    });

    test('270° rotated N handle pins South edge without inverting below minSizeUm', () {
      final origSouth = worldCorner(orig, 0, orig.heightUm / 2.0, 270.0);

      // At 270° CW, North sits on the LEFT (-X) and South on the RIGHT (+X).
      // Dragging N handle right (+50000) compresses toward South and clamps at minSizeUm.
      final resized = computeResizedBounds(
        original: orig,
        handle: ResizeHandle.n,
        dxUm: 50000,
        dyUm: 0,
        snapGridUm: 0,
        rotationDegrees: 270.0,
        minSizeUm: 2000,
      );

      expect(resized.heightUm, equals(2000));
      final newSouth = worldCorner(resized, 0, resized.heightUm / 2.0, 270.0);
      expect(newSouth.x, closeTo(origSouth.x, 2.0));
      expect(newSouth.y, closeTo(origSouth.y, 2.0));
    });
  });

  group('Drag-and-drop layer reorder & Base-to-Product inheritance sync', () {
    test('reorderLayerByTopFirstIndex moves layer and supports Undo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      final beforeTopFirst = container
          .read(designerProvider)
          .layersTopFirst
          .map((e) => e.element.id)
          .toList();
      expect(beforeTopFirst.length, greaterThanOrEqualTo(3));

      // Drag topmost layer (index 0) down to index 2 (onReorderItem final target index)
      ctrl.reorderLayerByTopFirstIndex(0, 2);
      final afterTopFirst = container
          .read(designerProvider)
          .layersTopFirst
          .map((e) => e.element.id)
          .toList();
      expect(afterTopFirst[2], equals(beforeTopFirst[0]));
      expect(afterTopFirst[0], equals(beforeTopFirst[1]));

      ctrl.undo();
      final undoneTopFirst = container
          .read(designerProvider)
          .layersTopFirst
          .map((e) => e.element.id)
          .toList();
      expect(undoneTopFirst, equals(beforeTopFirst));
    });

    test('Base layout changes propagate to Products, Base printer updates, and empty Base has zero variables', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      final ws = container.read(workspaceProvider);
      final base = ws.baseTemplates.first;
      final varA = ws.variants.first;

      // Empty Base template yields ZERO variables (no phantom SKU/GTIN prompts)
      final emptyBase = BaseTemplate(
        id: 'empty-base',
        name: 'Boş Şablon',
        media: const MediaSpec(widthUm: 80000, heightUm: 80000),
        elements: const {},
        elementOrder: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      expect(extractTemplateVariableKeys(emptyBase), isEmpty);
      expect(
        variantDisplayTitle(
          ProductVariant(
            id: 'v1',
            baseTemplateId: 'empty-base',
            sku: '',
            name: 'Deneme Ürün',
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          ),
        ),
        equals('Deneme Ürün'),
      );

      // Dynamic variable extraction discovers all Base {{variables}}
      final discoveredKeys = extractTemplateVariableKeys(base);
      expect(
        discoveredKeys,
        containsAll(const ['product_name', 'gtin', 'lot', 'sku']),
      );

      // Assign default printer on Base + Undo
      ctrl.openDocument(base: base);
      ctrl.updateBaseDefaultPrinter('printer-ga2408t');
      expect(
        container.read(designerProvider).baseTemplate.defaultPrinterId,
        equals('printer-ga2408t'),
      );
      ctrl.undo();
      expect(
        container.read(designerProvider).baseTemplate.defaultPrinterId,
        equals(base.defaultPrinterId),
      );

      // Move {{product_name}} in Base and save
      ctrl.updateElementProperties('el-title', {
        ElementPropertyKeys.xUm: 15000,
        ElementPropertyKeys.yUm: 22000,
      });
      await ctrl.saveChanges();

      // Open Product varA using saved Base -> {{product_name}} sits at (15000, 22000)
      final updatedBase = container
          .read(workspaceProvider)
          .baseTemplates
          .firstWhere((b) => b.id == base.id);
      ctrl.openDocument(base: updatedBase, variant: varA);

      final prodState = container.read(designerProvider);
      expect(prodState.isEditingVariant, isTrue);
      final titleOnProd = prodState.effective.elements.firstWhere(
        (e) => e.id == 'el-title',
      );
      expect(titleOnProd.xUm, equals(15000));
      expect(titleOnProd.yUm, equals(22000));

      // Product edits directly without any layout lock, then Promotes straight to Base
      ctrl.updateElementProperties('el-title', {
        ElementPropertyKeys.xUm: 19000,
      });
      final promotedCount = await ctrl.promoteToBase(promoteAll: true);
      expect(promotedCount, greaterThanOrEqualTo(1));

      final baseAfterPromote = container
          .read(workspaceProvider)
          .baseTemplates
          .firstWhere((b) => b.id == base.id);
      expect(baseAfterPromote.elements['el-title']!.xUm, equals(19000));
    });

    test('Product mode supports drag-and-drop layer reorder, Undo, and Promote to Base', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      final ws = container.read(workspaceProvider);
      final base = ws.baseTemplates.first;
      final varA = ws.variants.first;

      ctrl.openDocument(base: base, variant: varA);
      final beforeTopFirst = container
          .read(designerProvider)
          .layersTopFirst
          .map((e) => e.element.id)
          .toList();
      expect(beforeTopFirst.length, greaterThanOrEqualTo(3));

      // Drag topmost layer down to index 2 in Product mode
      ctrl.reorderLayerByTopFirstIndex(0, 2);
      final stateAfter = container.read(designerProvider);
      expect(stateAfter.isDirty, isTrue);
      expect(stateAfter.activeVariant!.hasLayoutOverrides, isTrue);
      expect(stateAfter.activeVariant!.elementOrderOverride, isNotNull);
      final afterTopFirst = stateAfter.layersTopFirst
          .map((e) => e.element.id)
          .toList();
      expect(afterTopFirst[2], equals(beforeTopFirst[0]));

      // Undo restores original Product layer order
      ctrl.undo();
      expect(
        container
            .read(designerProvider)
            .layersTopFirst
            .map((e) => e.element.id)
            .toList(),
        equals(beforeTopFirst),
      );

      // Re-apply and Promote to Base -> BaseTemplate.elementOrder gets updated!
      ctrl.reorderLayerByTopFirstIndex(0, 2);
      final promoted = await ctrl.promoteToBase(promoteAll: true);
      expect(promoted, greaterThanOrEqualTo(1));
      final updatedBase = container
          .read(workspaceProvider)
          .baseTemplates
          .firstWhere((b) => b.id == base.id);
      expect(updatedBase.elementOrder.reversed.toList(), equals(afterTopFirst));
    });

    test('BarcodeElement custom HRI font size, bold, and alignment override cleanly', () {
      const bc = BarcodeElement(
        id: 'bc1',
        name: 'Barkod',
        xUm: 5000,
        yUm: 20000,
        widthUm: 60000,
        heightUm: 20000,
        symbology: BarcodeSymbology.code128,
        data: '1234567890',
      );
      final styled = bc.applyPropertyOverrides({
        ElementPropertyKeys.humanReadableFontSizePt: 14.0,
        ElementPropertyKeys.humanReadableBold: true,
        ElementPropertyKeys.humanReadableAlignment: TextAlignment.right.name,
      });
      expect(styled.humanReadableFontSizePt, equals(14.0));
      expect(styled.humanReadableBold, isTrue);
      expect(styled.humanReadableAlignment, equals(TextAlignment.right));
      final roundTrip = BarcodeElement.fromJson(styled.toJson());
      expect(roundTrip.humanReadableFontSizePt, equals(14.0));
      expect(roundTrip.humanReadableBold, isTrue);
      expect(roundTrip.humanReadableAlignment, equals(TextAlignment.right));
    });

    test('findEmptyPlacement ignores hollow frame and avoids existing elements', () {
      const media = MediaSpec(widthUm: 80000, heightUm: 80000);
      const existing = <LabelElement>[
        ShapeElement(
          id: 'frame',
          name: 'Çerçeve',
          xUm: 2000,
          yUm: 2000,
          widthUm: 76000,
          heightUm: 76000,
          shapeKind: ShapeKind.rectangle,
          filled: false,
        ),
        TextElement(
          id: 'top-block',
          name: 'Üst Blok',
          xUm: 4000,
          yUm: 4000,
          widthUm: 70000,
          heightUm: 20000,
          text: 'Üst Metin',
        ),
      ];

      final spot = findEmptyPlacement(
        media: media,
        existingElements: existing,
        itemWidthUm: 20000,
        itemHeightUm: 10000,
        snapGridUm: 1000,
      );

      final placed = ElementBounds(
        xUm: spot.xUm,
        yUm: spot.yUm,
        widthUm: 20000,
        heightUm: 10000,
      );
      final topBounds = ElementBounds.fromElement(existing[1]);
      expect(placed.intersects(topBounds), isFalse);
      expect(placed.top, greaterThanOrEqualTo(topBounds.bottom));
    });

    test('upsertComputedField with autoAddLayer automatically adds & selects layer with single Undo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      final beforeCount = container.read(designerProvider).layersTopFirst.length;

      ctrl.upsertComputedField(
        ComputedFieldDefinition(
          key: 'lot_no',
          label: 'Lot Numarası',
          parts: const [
            ComputedFieldPart(source: ComputedPartSource.literal, value: '2612'),
          ],
        ),
        autoAddLayer: true,
      );

      final after = container.read(designerProvider);
      expect(after.baseTemplate.computedFields.containsKey('lot_no'), isTrue);
      expect(after.layersTopFirst.length, equals(beforeCount + 1));
      final selected = after.selectedElement;
      expect(selected, isA<TextElement>());
      expect((selected! as TextElement).text, equals('{{lot_no}}'));
      expect(selected.name, equals('Lot Numarası'));

      ctrl.undo();
      final undone = container.read(designerProvider);
      expect(undone.baseTemplate.computedFields.containsKey('lot_no'), isFalse);
      expect(undone.layersTopFirst.length, equals(beforeCount));
    });

    test('moveLayerToCanvasPoint unhides, repositions, selects layer, and supports Undo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(designerProvider.notifier);
      final targetEl = container.read(designerProvider).effective.elements.last;
      final origX = targetEl.xUm;
      final origY = targetEl.yUm;

      // Hide layer first, then drop it onto canvas at (15mm, 25mm)
      ctrl.toggleElementVisibility(targetEl.id);
      expect(
        container
            .read(designerProvider)
            .layersTopFirst
            .firstWhere((l) => l.element.id == targetEl.id)
            .isEffectivelyVisible,
        isFalse,
      );

      ctrl.moveLayerToCanvasPoint(targetEl.id, xUm: 15000, yUm: 25000);
      final moved = container.read(designerProvider);
      expect(moved.selectedElementId, equals(targetEl.id));
      final movedEl = moved.effective.elements.firstWhere(
        (e) => e.id == targetEl.id,
      );
      expect(movedEl.visible, isTrue);
      expect(movedEl.xUm, equals(15000));
      expect(movedEl.yUm, equals(25000));

      ctrl.undo();
      final reverted = container
          .read(designerProvider)
          .baseTemplate
          .elements[targetEl.id]!;
      expect(reverted.xUm, equals(origX));
      expect(reverted.yUm, equals(origY));
      expect(reverted.visible, isFalse);
    });
  });
}
