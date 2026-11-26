import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/utils/status_utils.dart';

/// Bentuk penanda titik grafik (DESIGN.md 6.7 butir 5).
///
/// Satu sumber untuk penanda di grafik dan ikon legenda, sehingga bentuknya
/// tidak dapat berbeda: Normal = lingkaran, Waspada = belah ketupat,
/// Bahaya = segitiga.
enum SeriesMarkerShape { circle, diamond, triangle }

SeriesMarkerShape markerShapeForStatus(String? status) => switch (status) {
  StatusLevels.warning => SeriesMarkerShape.diamond,
  StatusLevels.danger => SeriesMarkerShape.triangle,
  _ => SeriesMarkerShape.circle,
};

/// Jalur bentuk penanda di sekitar [center] dengan jari-jari [radius].
Path markerPath(SeriesMarkerShape shape, Offset center, double radius) {
  final path = Path();
  switch (shape) {
    case SeriesMarkerShape.circle:
      path.addOval(Rect.fromCircle(center: center, radius: radius));
    case SeriesMarkerShape.diamond:
      path
        ..moveTo(center.dx, center.dy - radius)
        ..lineTo(center.dx + radius, center.dy)
        ..lineTo(center.dx, center.dy + radius)
        ..lineTo(center.dx - radius, center.dy)
        ..close();
    case SeriesMarkerShape.triangle:
      path
        ..moveTo(center.dx, center.dy - radius)
        ..lineTo(center.dx + radius, center.dy + radius)
        ..lineTo(center.dx - radius, center.dy + radius)
        ..close();
  }
  return path;
}

/// Penanda titik pada grafik `fl_chart` (cincin 2 px warna `surface`).
class SeriesDotPainter extends FlDotPainter {
  const SeriesDotPainter({
    required this.shape,
    required this.color,
    required this.ring,
    this.radius = 5,
  });

  final SeriesMarkerShape shape;
  final Color color;
  final Color ring;
  final double radius;

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    final path = markerPath(shape, offsetInCanvas, radius);
    canvas.drawPath(
      path,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  Size getSize(FlSpot spot) => Size(radius * 2, radius * 2);

  @override
  Color get mainColor => color;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => [shape, color, ring, radius];
}

/// Ikon legenda dengan bentuk yang sama persis dengan penanda grafik.
class SeriesMarker extends StatelessWidget {
  const SeriesMarker({
    super.key,
    required this.shape,
    required this.color,
    required this.ring,
    this.size = 12,
  });

  final SeriesMarkerShape shape;
  final Color color;
  final Color ring;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SeriesMarkerPainter(shape: shape, color: color, ring: ring),
    );
  }
}

class _SeriesMarkerPainter extends CustomPainter {
  const _SeriesMarkerPainter({
    required this.shape,
    required this.color,
    required this.ring,
  });

  final SeriesMarkerShape shape;
  final Color color;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 1;
    final path = markerPath(shape, center, radius);
    canvas.drawPath(
      path,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_SeriesMarkerPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.color != color ||
      oldDelegate.ring != ring;
}
