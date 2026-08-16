import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../data/models/hazard_type.dart';

/// Utility for generating custom Google Maps marker bitmaps.
///
/// Renders a Canvas-based marker with hazard icon, colored background,
/// and confirmation count badge. Caches generated bitmaps per (type, count)
/// to avoid re-rendering on every frame.
class HazardMarkerBuilder {
  HazardMarkerBuilder._();

  /// Cache of generated marker bitmaps.
  static final Map<String, BitmapDescriptor> _cache = {};

  /// Get or create a custom marker for the given hazard type and count.
  static Future<BitmapDescriptor> getMarker({
    required HazardType type,
    required int confirmations,
  }) async {
    final cacheKey = '${type.value}_$confirmations';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    final descriptor = await _renderMarker(type, confirmations);
    _cache[cacheKey] = descriptor;
    return descriptor;
  }

  /// Clear the marker cache.
  static void clearCache() {
    _cache.clear();
  }

  static Future<BitmapDescriptor> _renderMarker(
    HazardType type,
    int confirmations,
  ) async {
    const double markerSize = 80;
    const double badgeSize = 24;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Draw marker background (teardrop shape)
    final bgPaint = Paint()..color = type.color;
    final shadowPaint = Paint()
      ..color = type.color.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    // Shadow
    canvas.drawCircle(
      const Offset(markerSize / 2, markerSize / 2 - 4),
      markerSize / 2.5,
      shadowPaint,
    );

    // Main circle
    canvas.drawCircle(
      const Offset(markerSize / 2, markerSize / 2 - 4),
      markerSize / 2.5,
      bgPaint,
    );

    // Inner white circle for icon
    final innerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(
      const Offset(markerSize / 2, markerSize / 2 - 4),
      markerSize / 3.5,
      innerPaint,
    );

    // Icon placeholder (center dot in hazard color)
    final iconPaint = Paint()..color = type.color;
    canvas.drawCircle(
      const Offset(markerSize / 2, markerSize / 2 - 4),
      6,
      iconPaint,
    );

    // Pointer triangle at bottom
    final pointerPath = Path()
      ..moveTo(markerSize / 2 - 8, markerSize / 2 + 12)
      ..lineTo(markerSize / 2, markerSize - 4)
      ..lineTo(markerSize / 2 + 8, markerSize / 2 + 12)
      ..close();
    canvas.drawPath(pointerPath, bgPaint);

    // Confirmation count badge (top-right)
    if (confirmations > 1) {
      final badgeX = markerSize - badgeSize / 2 - 4;
      const badgeY = 4.0;

      // Badge background
      final badgePaint = Paint()..color = Colors.white;
      final badgeShadow = Paint()
        ..color = Colors.black.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      canvas.drawCircle(
        Offset(badgeX, badgeY + badgeSize / 2),
        badgeSize / 2,
        badgeShadow,
      );
      canvas.drawCircle(
        Offset(badgeX, badgeY + badgeSize / 2),
        badgeSize / 2,
        badgePaint,
      );

      // Badge text
      final textPainter = TextPainter(
        text: TextSpan(
          text: confirmations > 99 ? '99+' : '$confirmations',
          style: TextStyle(
            color: type.color,
            fontSize: confirmations > 99 ? 8 : 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          badgeX - textPainter.width / 2,
          badgeY + (badgeSize - textPainter.height) / 2,
        ),
      );
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(markerSize.toInt(), markerSize.toInt());
    final bytes =
        await image.toByteData(format: ui.ImageByteFormat.png);

    if (bytes == null) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    }

    return BitmapDescriptor.bytes(bytes.buffer.asUint8List());
  }
}
