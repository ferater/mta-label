/// NiceLabel-inspired visual print orientation selector (`Portre / Yatay` +
/// `Çevrildi (180°)`) with live side-by-side `Yazıcı Düzeni` (printer output)
/// and `Ekran Görünümü` (upright screen canvas) diagrams.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'touch_inputs.dart';

/// Maps (`isLandscape`, `isFlipped`) <-> [LabelRotation]:
/// - Portre + Normal    -> `0°`
/// - Yatay + Normal     -> `90°`
/// - Portre + Çevrildi  -> `180°`
/// - Yatay + Çevrildi   -> `270°`
LabelRotation orientationFromLayout({
  required bool isLandscape,
  required bool isFlipped,
}) {
  if (!isLandscape && !isFlipped) return LabelRotation.deg0;
  if (isLandscape && !isFlipped) return LabelRotation.deg90;
  if (!isLandscape && isFlipped) return LabelRotation.deg180;
  return LabelRotation.deg270;
}

/// Touch-friendly orientation picker with live `Yazıcı Düzeni` vs `Ekran Görünümü`
/// preview icons matching NiceLabel's `Etiket Özellikleri -> Kağıt` workflow.
class PrintOrientationSelector extends StatelessWidget {
  const PrintOrientationSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Yerleşim (Baskı Yönü)',
    this.media,
    this.compact = false,
  });

  final LabelRotation value;
  final ValueChanged<LabelRotation> onChanged;
  final String label;
  final MediaSpec? media;
  final bool compact;

  bool get _isLandscape =>
      value == LabelRotation.deg90 || value == LabelRotation.deg270;

  bool get _isFlipped =>
      value == LabelRotation.deg180 || value == LabelRotation.deg270;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final subtitle = media == null
        ? '${_isLandscape ? "Yatay" : "Portre"}${_isFlipped ? " • Çevrildi" : ""} (${value.degrees}°)'
        : 'Fiziksel Rulo: ${DotConverter.umToMm(media!.copyWith(printOrientation: value).physicalWidthUm).toStringAsFixed(0)} × '
              '${DotConverter.umToMm(media!.copyWith(printOrientation: value).physicalHeightUm).toStringAsFixed(0)} mm (${value.degrees}°)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Text(label, style: theme.textTheme.labelMedium),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final showIcons = constraints.maxWidth >= 380;
            final h = compact ? 34.0 : 38.0;
            return Row(
              children: [
                Expanded(
                  child: TouchSegmentedTabs<bool>(
                    value: _isLandscape,
                    height: h,
                    options: [
                      TouchTabOption(
                        value: false,
                        label: 'Portre',
                        icon: showIcons ? Icons.stay_current_portrait : null,
                      ),
                      TouchTabOption(
                        value: true,
                        label: 'Yatay',
                        icon: showIcons ? Icons.stay_current_landscape : null,
                      ),
                    ],
                    onChanged: (landscape) => onChanged(
                      orientationFromLayout(
                        isLandscape: landscape,
                        isFlipped: _isFlipped,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TouchSegmentedTabs<bool>(
                    value: _isFlipped,
                    height: h,
                    options: [
                      const TouchTabOption(value: false, label: 'Normal'),
                      TouchTabOption(
                        value: true,
                        label: 'Çevrildi',
                        icon: showIcons ? Icons.rotate_90_degrees_cw : null,
                      ),
                    ],
                    onChanged: (flipped) => onChanged(
                      orientationFromLayout(
                        isLandscape: _isLandscape,
                        isFlipped: flipped,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: compact ? 8 : 12,
          ),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _PreviewTile(
                    caption: 'Yazıcı Düzeni',
                    size: compact ? 64 : 78,
                    painter: _PrinterPreviewPainter(
                      orientation: value,
                      bodyColor: cs.onSurfaceVariant,
                      paperColor: Colors.white,
                      inkColor: const Color(0xFF0F172A),
                      accentColor: cs.primary,
                    ),
                  ),
                  Icon(
                    Icons.compare_arrows,
                    size: 18,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  _PreviewTile(
                    caption: 'Ekran Görünümü',
                    size: compact ? 64 : 78,
                    painter: _ScreenPreviewPainter(
                      bodyColor: cs.onSurfaceVariant,
                      paperColor: Colors.white,
                      inkColor: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.caption,
    required this.size,
    required this.painter,
  });

  final String caption;
  final double size;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: painter),
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// Paints a thermal printer with paper exiting downward showing rotated
/// `ABC + barcode + 123456` matching the active [orientation].
class _PrinterPreviewPainter extends CustomPainter {
  const _PrinterPreviewPainter({
    required this.orientation,
    required this.bodyColor,
    required this.paperColor,
    required this.inkColor,
    required this.accentColor,
  });

  final LabelRotation orientation;
  final Color bodyColor;
  final Color paperColor;
  final Color inkColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPaint = Paint()..color = bodyColor.withValues(alpha: 0.72);
    // Printer top tray
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.04, w * 0.52, h * 0.14),
        const Radius.circular(3),
      ),
      bodyPaint,
    );
    // Printer main body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.16, w * 0.84, h * 0.36),
        const Radius.circular(6),
      ),
      bodyPaint,
    );
    // Output slot slit
    canvas.drawRect(
      Rect.fromLTWH(w * 0.18, h * 0.30, w * 0.64, h * 0.07),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Exiting paper label
    final paperRect = Rect.fromLTWH(w * 0.21, h * 0.32, w * 0.58, h * 0.64);
    canvas.drawRect(paperRect, Paint()..color = paperColor);
    canvas.drawRect(
      paperRect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    _paintSampleLabelContent(
      canvas,
      paperRect.deflate(3),
      inkColor,
      rotationDegrees: orientation.degrees.toDouble(),
    );
  }

  @override
  bool shouldRepaint(covariant _PrinterPreviewPainter oldDelegate) =>
      oldDelegate.orientation != orientation ||
      oldDelegate.bodyColor != bodyColor;
}

/// Paints a desktop monitor displaying upright `ABC + barcode + 123456`.
class _ScreenPreviewPainter extends CustomPainter {
  const _ScreenPreviewPainter({
    required this.bodyColor,
    required this.paperColor,
    required this.inkColor,
  });

  final Color bodyColor;
  final Color paperColor;
  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final framePaint = Paint()..color = bodyColor.withValues(alpha: 0.72);
    // Monitor bezel
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.08, w * 0.88, h * 0.64),
        const Radius.circular(6),
      ),
      framePaint,
    );
    // Stand neck + foot
    canvas.drawRect(
      Rect.fromLTWH(w * 0.42, h * 0.72, w * 0.16, h * 0.14),
      framePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.85, w * 0.52, h * 0.09),
        const Radius.circular(3),
      ),
      framePaint,
    );

    // Upright white label screen
    final screenRect = Rect.fromLTWH(w * 0.12, h * 0.14, w * 0.76, h * 0.52);
    canvas.drawRect(screenRect, Paint()..color = paperColor);

    _paintSampleLabelContent(
      canvas,
      screenRect.deflate(3),
      inkColor,
      rotationDegrees: 0,
    );
  }

  @override
  bool shouldRepaint(covariant _ScreenPreviewPainter oldDelegate) =>
      oldDelegate.bodyColor != bodyColor;
}

/// Draws tiny `ABC` + barcode bars + `123456` rotated around [rect.center].
void _paintSampleLabelContent(
  Canvas canvas,
  Rect rect,
  Color inkColor, {
  required double rotationDegrees,
}) {
  canvas.save();
  canvas.clipRect(rect);
  canvas.translate(rect.center.dx, rect.center.dy);
  if (rotationDegrees != 0) {
    canvas.rotate(rotationDegrees * math.pi / 180.0);
  }

  final side = math.min(rect.width, rect.height);
  final barW = side * 0.78;
  final barH = side * 0.30;

  // Top "ABC"
  final topTp = TextPainter(
    text: TextSpan(
      text: 'ABC',
      style: TextStyle(
        color: inkColor,
        fontSize: math.max(7, side * 0.20),
        fontWeight: FontWeight.w800,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  topTp.paint(canvas, Offset(-topTp.width / 2, -barH / 2 - topTp.height - 1));

  // Center barcode stripes
  final barPaint = Paint()..color = inkColor;
  const pattern = [2, 1, 1, 2, 3, 1, 1, 2, 1, 2, 1, 1, 2];
  final totalUnits = pattern.fold<int>(0, (a, b) => a + b);
  final unitW = barW / totalUnits;
  var cursor = -barW / 2;
  for (var i = 0; i < pattern.length; i++) {
    final segW = pattern[i] * unitW;
    if (i.isEven) {
      canvas.drawRect(Rect.fromLTWH(cursor, -barH / 2, segW, barH), barPaint);
    }
    cursor += segW;
  }

  // Bottom "123456"
  final botTp = TextPainter(
    text: TextSpan(
      text: '123456',
      style: TextStyle(
        color: inkColor,
        fontSize: math.max(6, side * 0.16),
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  botTp.paint(canvas, Offset(-botTp.width / 2, barH / 2 + 1));

  canvas.restore();
}
