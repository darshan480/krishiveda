import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';

/// Detailed, recognizable multi-color agricultural illustrations for the six
/// approved Home "Farm Essentials" cards using green, mint, and golden accents.
class FarmEssentialIcon extends StatelessWidget {
  const FarmEssentialIcon({
    super.key,
    required this.featureId,
    this.size = 36,
  });

  final String featureId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FarmEssentialIconPainter(featureId: featureId),
      ),
    );
  }
}

class _FarmEssentialIconPainter extends CustomPainter {
  const _FarmEssentialIconPainter({required this.featureId});

  final String featureId;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint greenFill = Paint()..color = AppColors.primaryGreen;
    final Paint darkGreenFill = Paint()..color = AppColors.primaryGreenDark;
    final Paint mintFill = Paint()..color = const Color(0xFF86EFAC);
    final Paint softMintFill = Paint()..color = const Color(0xFFDCFCE7);
    final Paint goldFill = Paint()..color = AppColors.weatherSun;
    final Paint softGoldFill = Paint()..color = AppColors.weatherSunSoft;
    final Paint greenStroke = Paint()
      ..color = AppColors.primaryGreenDark
      ..strokeWidth = w * 0.065
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (featureId) {
      case 'agri_equipment':
        // Detailed tractor with cab window, exhaust, headlights & treaded wheels
        // Ground shadow
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.10, h * 0.82, w * 0.80, h * 0.08),
            Radius.circular(w * 0.04),
          ),
          softMintFill,
        );
        // Tractor cab
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.18, h * 0.18, w * 0.30, h * 0.28),
            Radius.circular(w * 0.06),
          ),
          greenFill,
        );
        // Cab window
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.23, h * 0.23, w * 0.19, h * 0.15),
            Radius.circular(w * 0.04),
          ),
          softMintFill,
        );
        // Engine hood
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.64, h * 0.24),
            Radius.circular(w * 0.07),
          ),
          greenFill,
        );
        // Hood stripe & golden headlight
        canvas.drawLine(
          Offset(w * 0.50, h * 0.50),
          Offset(w * 0.72, h * 0.50),
          Paint()
            ..color = const Color(0xFF86EFAC)
            ..strokeWidth = w * 0.05
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(w * 0.78, h * 0.49), w * 0.045, goldFill);
        // Exhaust pipe
        canvas.drawLine(
          Offset(w * 0.62, h * 0.42),
          Offset(w * 0.62, h * 0.22),
          greenStroke,
        );
        // Rear large wheel & front wheel
        canvas.drawCircle(Offset(w * 0.28, h * 0.70), w * 0.16, darkGreenFill);
        canvas.drawCircle(Offset(w * 0.28, h * 0.70), w * 0.08, mintFill);
        canvas.drawCircle(Offset(w * 0.28, h * 0.70), w * 0.04, goldFill);
        canvas.drawCircle(Offset(w * 0.70, h * 0.74), w * 0.12, darkGreenFill);
        canvas.drawCircle(Offset(w * 0.70, h * 0.74), w * 0.05, goldFill);

      case 'crop_disease':
        // Detailed leaf with veins + golden magnifying lens & scan cross
        final Path leaf = Path()
          ..moveTo(w * 0.16, h * 0.80)
          ..quadraticBezierTo(w * 0.12, h * 0.22, w * 0.78, h * 0.14)
          ..quadraticBezierTo(w * 0.74, h * 0.68, w * 0.16, h * 0.80);
        canvas.drawPath(leaf, greenFill);
        // Leaf stem & veins
        final Paint veinPaint = Paint()
          ..color = const Color(0xFFDCFCE7)
          ..strokeWidth = w * 0.05
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(w * 0.18, h * 0.78),
          Offset(w * 0.58, h * 0.34),
          veinPaint,
        );
        canvas.drawLine(
          Offset(w * 0.32, h * 0.62),
          Offset(w * 0.30, h * 0.44),
          veinPaint,
        );
        canvas.drawLine(
          Offset(w * 0.44, h * 0.50),
          Offset(w * 0.56, h * 0.52),
          veinPaint,
        );
        // Magnifier glass with soft gold tint
        canvas.drawCircle(Offset(w * 0.68, h * 0.64), w * 0.17, softGoldFill);
        canvas.drawCircle(
          Offset(w * 0.68, h * 0.64),
          w * 0.17,
          Paint()
            ..color = AppColors.weatherSun
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.065,
        );
        canvas.drawCircle(Offset(w * 0.68, h * 0.64), w * 0.06, goldFill);
        canvas.drawLine(
          Offset(w * 0.80, h * 0.76),
          Offset(w * 0.90, h * 0.87),
          Paint()
            ..color = AppColors.weatherSun
            ..strokeWidth = w * 0.08
            ..strokeCap = StrokeCap.round,
        );

      case 'my_crop':
        // Lush soil bed, central stem, twin curved leaves & golden wheat ear
        canvas.drawArc(
          Rect.fromLTWH(w * 0.14, h * 0.68, w * 0.72, h * 0.28),
          3.14,
          3.14,
          true,
          darkGreenFill,
        );
        canvas.drawLine(
          Offset(w * 0.50, h * 0.74),
          Offset(w * 0.50, h * 0.22),
          greenStroke,
        );
        final Path leftLeaf = Path()
          ..moveTo(w * 0.50, h * 0.56)
          ..quadraticBezierTo(w * 0.22, h * 0.54, w * 0.18, h * 0.36)
          ..quadraticBezierTo(w * 0.42, h * 0.38, w * 0.50, h * 0.56);
        canvas.drawPath(leftLeaf, greenFill);
        final Path rightLeaf = Path()
          ..moveTo(w * 0.50, h * 0.50)
          ..quadraticBezierTo(w * 0.78, h * 0.48, w * 0.82, h * 0.30)
          ..quadraticBezierTo(w * 0.58, h * 0.32, w * 0.50, h * 0.50);
        canvas.drawPath(rightLeaf, mintFill);
        // Golden grain head
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.20),
            width: w * 0.16,
            height: h * 0.20,
          ),
          goldFill,
        );

      case 'waste_to_value':
        // Recycling eco-loop with leaf & golden coin value center
        final Rect ringRect = Rect.fromCircle(
          center: Offset(w * 0.50, h * 0.50),
          radius: w * 0.33,
        );
        final Paint arcPaint = Paint()
          ..color = AppColors.primaryGreen
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.085
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(ringRect, -0.4, 2.3, false, arcPaint);
        canvas.drawArc(ringRect, 2.75, 2.3, false, arcPaint);
        // Arrowheads
        canvas.drawCircle(Offset(w * 0.81, h * 0.38), w * 0.06, darkGreenFill);
        canvas.drawCircle(Offset(w * 0.19, h * 0.62), w * 0.06, darkGreenFill);
        // Golden value coin center
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.17, softGoldFill);
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.50),
          w * 0.17,
          Paint()
            ..color = AppColors.weatherSun
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.05,
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.07, goldFill);

      case 'smart_irrigation':
        // Water droplet + sprouting leaf + golden smart-sensor rings
        final Path drop = Path()
          ..moveTo(w * 0.46, h * 0.14)
          ..quadraticBezierTo(w * 0.74, h * 0.48, w * 0.70, h * 0.66)
          ..arcToPoint(
            Offset(w * 0.22, h * 0.66),
            radius: Radius.circular(w * 0.24),
          )
          ..quadraticBezierTo(w * 0.18, h * 0.48, w * 0.46, h * 0.14);
        canvas.drawPath(drop, greenFill);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.43, h * 0.66),
            width: w * 0.24,
            height: h * 0.20,
          ),
          1.4,
          1.5,
          false,
          Paint()
            ..color = const Color(0xFFDCFCE7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.065
            ..strokeCap = StrokeCap.round,
        );
        // Golden wireless/smart signal waves at top-right
        canvas.drawCircle(Offset(w * 0.74, h * 0.28), w * 0.065, goldFill);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.74, h * 0.28), radius: w * 0.14),
          -1.2,
          1.4,
          false,
          Paint()
            ..color = AppColors.weatherSun
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.05
            ..strokeCap = StrokeCap.round,
        );

      case 'government_schemes':
      default:
        // Civic document shield with golden emblem & mint check
        final Path shield = Path()
          ..moveTo(w * 0.50, h * 0.12)
          ..lineTo(w * 0.84, h * 0.24)
          ..lineTo(w * 0.84, h * 0.54)
          ..quadraticBezierTo(w * 0.82, h * 0.78, w * 0.50, h * 0.88)
          ..quadraticBezierTo(w * 0.18, h * 0.78, w * 0.16, h * 0.54)
          ..lineTo(w * 0.16, h * 0.24)
          ..close();
        canvas.drawPath(shield, greenFill);
        canvas.drawCircle(Offset(w * 0.50, h * 0.48), w * 0.19, softGoldFill);
        canvas.drawCircle(Offset(w * 0.50, h * 0.48), w * 0.12, goldFill);
        canvas.drawCircle(Offset(w * 0.50, h * 0.48), w * 0.05, softMintFill);
    }
  }

  @override
  bool shouldRepaint(covariant _FarmEssentialIconPainter oldDelegate) =>
      oldDelegate.featureId != featureId;
}
