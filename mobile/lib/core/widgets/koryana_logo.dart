import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class KoryanaLogo extends StatelessWidget {
  final double size;
  const KoryanaLogo({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF050C1C), Color(0xFF0F2552)],
        ),
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(
          color: AppTheme.metallicSilver.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryEmerald.withValues(alpha: 0.22),
            blurRadius: size * 0.25,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(painter: _KoryanaCrestPainter()),
    );
  }
}

class _KoryanaCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 108.0;

    final crestPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * s
      ..strokeJoin = StrokeJoin.round;

    final crestPath = Path()
      ..moveTo(54 * s, 18 * s)
      ..lineTo(83 * s, 29 * s)
      ..lineTo(78 * s, 66 * s)
      ..lineTo(54 * s, 89 * s)
      ..lineTo(30 * s, 66 * s)
      ..lineTo(25 * s, 29 * s)
      ..close();
    canvas.drawPath(crestPath, crestPaint);

    final carPaint = Paint()..color = Colors.white;
    final carPath = Path()
      ..moveTo(37 * s, 45 * s)
      ..lineTo(44 * s, 34 * s)
      ..lineTo(64 * s, 34 * s)
      ..lineTo(71 * s, 45 * s)
      ..lineTo(76 * s, 50 * s)
      ..lineTo(74 * s, 59 * s)
      ..lineTo(34 * s, 59 * s)
      ..lineTo(32 * s, 50 * s)
      ..close();
    canvas.drawPath(carPath, carPaint);

    final cutout = Paint()..color = const Color(0xFF0A1836);
    final wind = Path()
      ..moveTo(42 * s, 44.5 * s)
      ..lineTo(46.5 * s, 37.2 * s)
      ..lineTo(61.5 * s, 37.2 * s)
      ..lineTo(66 * s, 44.5 * s)
      ..close();
    canvas.drawPath(wind, cutout);

    final grille = Path()
      ..moveTo(44 * s, 53 * s)
      ..lineTo(64 * s, 53 * s)
      ..lineTo(61.5 * s, 57.8 * s)
      ..lineTo(46.5 * s, 57.8 * s)
      ..close();
    canvas.drawPath(grille, cutout);

    final emerald = Paint()..color = const Color(0xFF00D2A0);
    final ledL = Path()
      ..moveTo(34.5 * s, 50 * s)
      ..lineTo(43 * s, 52 * s)
      ..lineTo(41.8 * s, 54.6 * s)
      ..lineTo(34 * s, 52.8 * s)
      ..close();
    final ledR = Path()
      ..moveTo(73.5 * s, 50 * s)
      ..lineTo(65 * s, 52 * s)
      ..lineTo(66.2 * s, 54.6 * s)
      ..lineTo(74 * s, 52.8 * s)
      ..close();
    canvas.drawPath(ledL, emerald);
    canvas.drawPath(ledR, emerald);

    final road = Path()
      ..moveTo(37 * s, 75 * s)
      ..quadraticBezierTo(48 * s, 63 * s, 70 * s, 61 * s)
      ..quadraticBezierTo(54 * s, 68 * s, 46 * s, 80 * s)
      ..close();
    canvas.drawPath(road, emerald);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
