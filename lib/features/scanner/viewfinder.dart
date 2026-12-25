import 'package:flutter/widgets.dart';

/// Shows where to hold the QR code: a clear square with corner marks in a
/// dimmed camera image.
class Viewfinder extends StatelessWidget {
  const Viewfinder({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: CustomPaint(painter: _ViewfinderPainter(), size: Size.infinite),
  );
}

class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter();

  static const _side = 248.0;
  static const _radius = 28.0;

  /// Length of the straight part of a corner mark.
  static const _arm = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: _side,
      height: _side,
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(
          RRect.fromRectAndRadius(frame, const Radius.circular(_radius)),
        ),
      Paint()..color = const Color(0x73000000),
    );

    final mark = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    // The top left mark, mirrored into the other corners.
    final corner = Path()
      ..moveTo(0, _radius + _arm)
      ..lineTo(0, _radius)
      ..arcToPoint(
        const Offset(_radius, 0),
        radius: const Radius.circular(_radius),
      )
      ..lineTo(_radius + _arm, 0);
    for (final (origin, x, y) in [
      (frame.topLeft, 1.0, 1.0),
      (frame.topRight, -1.0, 1.0),
      (frame.bottomLeft, 1.0, -1.0),
      (frame.bottomRight, -1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..translate(origin.dx, origin.dy)
        ..scale(x, y)
        ..drawPath(corner, mark)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ViewfinderPainter oldDelegate) => false;
}
