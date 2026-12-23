import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/colors.dart';
import 'motion.dart';

enum Doodle { heart, star, squiggle, sparkle, bone, paw }

/// One small hand-drawn shape. Decoration only: screen readers skip it.
class DoodleMark extends StatelessWidget {
  const DoodleMark(this.shape, {super.key, this.size = 22, this.color = AppColors.primary, this.turn = 0});

  final Doodle shape;
  final double size;
  final Color color;

  /// Rotation in radians.
  final double turn;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Transform.rotate(
          angle: turn,
          child: CustomPaint(size: Size.square(size), painter: _DoodlePainter(shape, color)),
        ),
      );
}

/// Every shape is drawn on a 24 x 24 grid.
class _DoodlePainter extends CustomPainter {
  const _DoodlePainter(this.shape, this.color);

  final Doodle shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    switch (shape) {
      case Doodle.heart:
        canvas.drawPath(
            Path()
              ..moveTo(12, 20)
              ..cubicTo(2, 13, 2, 4, 8, 4)
              ..cubicTo(10.5, 4, 12, 6, 12, 8)
              ..cubicTo(12.5, 5, 15, 3.5, 17, 4)
              ..cubicTo(23, 5.5, 21, 14, 11, 20.5),
            line);
      case Doodle.star:
        canvas.drawPath(
            Path()
              ..moveTo(12, 3)
              ..lineTo(14.6, 9)
              ..lineTo(21, 9.6)
              ..lineTo(16.2, 14)
              ..lineTo(17.8, 20.5)
              ..lineTo(12, 17)
              ..lineTo(6.3, 20.4)
              ..lineTo(7.8, 14)
              ..lineTo(3, 9.6)
              ..lineTo(9.4, 9)
              ..close(),
            line);
      case Doodle.squiggle:
        canvas.drawPath(
            Path()
              ..moveTo(2, 14)
              ..quadraticBezierTo(5, 7, 8, 12)
              ..quadraticBezierTo(11, 17, 14, 12)
              ..quadraticBezierTo(17, 7, 22, 11),
            line);
      case Doodle.sparkle:
        canvas
          ..drawLine(const Offset(5, 19), const Offset(3, 12), line)
          ..drawLine(const Offset(10, 15), const Offset(12, 5), line)
          ..drawLine(const Offset(15, 18), const Offset(21, 12), line);
      case Doodle.bone:
        canvas.drawPath(
            Path()
              ..moveTo(8, 10)
              ..cubicTo(5, 5, 0, 9, 4, 12)
              ..cubicTo(0, 15, 5, 19, 8, 14)
              ..lineTo(16, 14)
              ..cubicTo(19, 19, 24, 15, 20, 12)
              ..cubicTo(24, 9, 19, 5, 16, 10)
              ..close(),
            line);
      case Doodle.paw:
        for (final o in const [Offset(4.5, 11), Offset(9.2, 6), Offset(14.8, 6), Offset(19.5, 11)]) {
          canvas.drawOval(Rect.fromCenter(center: o, width: 4.2, height: 5.4), fill);
        }
        canvas.drawPath(
            Path()
              ..moveTo(12, 11)
              ..cubicTo(16, 11, 18.5, 16, 17.5, 18.5)
              ..cubicTo(16.5, 21, 14, 19.5, 12, 19.5)
              ..cubicTo(10, 19.5, 7.5, 21, 6.5, 18.5)
              ..cubicTo(5.5, 16, 8, 11, 12, 11),
            fill);
    }
  }

  @override
  bool shouldRepaint(_DoodlePainter old) => old.shape != shape || old.color != color;
}

/// Puts a few doodles in the right side of a coloured card, behind [child].
class DoodleCorner extends StatelessWidget {
  const DoodleCorner({super.key, required this.child, this.color = const Color(0xFF9C8AD6)});

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned(
              top: 14, right: 20, child: Pop(delay: 3, child: DoodleMark(Doodle.heart, color: color, turn: 0.2))),
          Positioned(
              top: 46,
              right: 58,
              child: Pop(delay: 5, child: DoodleMark(Doodle.star, size: 16, color: color, turn: -0.2))),
          Positioned(
              bottom: 14,
              right: 22,
              child: Pop(delay: 7, child: DoodleMark(Doodle.paw, size: 30, color: color, turn: 0.35))),
          child,
        ],
      );
}

/// The dog, cat and rabbit of PetConnect, cut off at the bottom so they look over an edge.
class PetFriends extends StatelessWidget {
  const PetFriends({super.key, this.height = 84});

  static const asset = 'assets/pet_connector/illustrations/pet_friends.svg';
  final double height;

  @override
  Widget build(BuildContext context) => PeekUp(
        height: height,
        child: SvgPicture.asset(asset, height: height, excludeFromSemantics: true),
      );
}
