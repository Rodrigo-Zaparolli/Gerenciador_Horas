part of '../tabela_projetos_widget.dart';

/// External-link outline, independent of cached Material icon fonts.
class _ProjectEdeskIconPainter extends CustomPainter {
  const _ProjectEdeskIconPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;
    final frame = Path()
      ..moveTo(size.width * .44, size.height * .22)
      ..lineTo(size.width * .18, size.height * .22)
      ..quadraticBezierTo(size.width * .11, size.height * .22,
          size.width * .11, size.height * .29)
      ..lineTo(size.width * .11, size.height * .82)
      ..quadraticBezierTo(size.width * .11, size.height * .89,
          size.width * .18, size.height * .89)
      ..lineTo(size.width * .71, size.height * .89)
      ..quadraticBezierTo(size.width * .78, size.height * .89,
          size.width * .78, size.height * .82)
      ..lineTo(size.width * .78, size.height * .56);
    canvas.drawPath(frame, paint);
    final arrow = Path()
      ..moveTo(size.width * .55, size.height * .11)
      ..lineTo(size.width * .89, size.height * .11)
      ..lineTo(size.width * .89, size.height * .45)
      ..moveTo(size.width * .89, size.height * .11)
      ..lineTo(size.width * .44, size.height * .56);
    canvas.drawPath(arrow, paint);
  }

  @override
  bool shouldRepaint(covariant _ProjectEdeskIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ProjectEmailIconPainter extends CustomPainter {
  const _ProjectEmailIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rect = Rect.fromLTRB(size.width * 0.08, size.height * 0.2,
        size.width * 0.92, size.height * 0.8);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.09)),
        paint);
    final flap = Path()
      ..moveTo(rect.left + size.width * 0.02, rect.top + size.height * 0.04)
      ..lineTo(size.width * 0.5, size.height * 0.52)
      ..lineTo(rect.right - size.width * 0.02, rect.top + size.height * 0.04);
    canvas.drawPath(flap, paint);
  }

  @override
  bool shouldRepaint(covariant _ProjectEmailIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
