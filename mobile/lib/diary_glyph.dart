import 'package:flutter/material.dart';

class DiaryGlyph extends StatelessWidget {
  const DiaryGlyph(this.kind, {required this.color, this.size = 22, super.key});
  final String kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _DiaryMark(kind, color));
}

class _DiaryMark extends CustomPainter {
  const _DiaryMark(this.kind, this.color);
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final ink = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final route = Path();
    switch (kind) {
      case 'brand':
        route.moveTo(4, 19);
        route.cubicTo(5, 11, 10, 6, 20, 5);
        route.cubicTo(19, 14, 12, 21, 4, 19);
        route.moveTo(7, 17);
        route.quadraticBezierTo(10, 12, 16, 9);
        route.moveTo(7, 8);
        route.lineTo(9, 4);
      case 'wellness':
        route.moveTo(5, 8);
        route.lineTo(7, 20);
        route.lineTo(17, 20);
        route.lineTo(19, 8);
        route.close();
        route.moveTo(7, 13);
        route.cubicTo(11, 10, 13, 16, 17, 13);
        route.moveTo(12, 3);
        route.lineTo(12, 5);
      case 'movement':
        route.moveTo(3, 18);
        route.cubicTo(7, 18, 8, 7, 12, 7);
        route.cubicTo(14, 7, 15, 13, 17, 13);
        route.lineTo(21, 5);
        route.moveTo(16, 5);
        route.lineTo(21, 5);
        route.lineTo(21, 10);
      case 'learning':
        route.moveTo(5, 4);
        route.lineTo(15, 4);
        route.lineTo(19, 8);
        route.lineTo(19, 20);
        route.lineTo(5, 20);
        route.close();
        route.moveTo(15, 4);
        route.lineTo(15, 8);
        route.lineTo(19, 8);
        route.moveTo(8, 13);
        route.lineTo(16, 13);
        route.moveTo(8, 16);
        route.lineTo(13, 16);
      default:
        route.moveTo(4, 12);
        route.lineTo(10, 18);
        route.lineTo(20, 7);
        route.moveTo(9, 7);
        route.lineTo(11, 9);
        route.moveTo(13, 4);
        route.lineTo(13, 7);
    }
    canvas.drawPath(route, ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DiaryMark oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
