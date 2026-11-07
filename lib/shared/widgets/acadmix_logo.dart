import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Pixel-perfect branded logo for Acadmix AI
/// Replicates the shield with graduation cap and growth arrow,
/// plus the "Acadmix AI" typography with green pill badge.
class AcadmixLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool isDark;

  const AcadmixLogo({
    super.key,
    this.size = 76.0,
    this.showText = true,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!showText) {
      return _buildShieldIcon(size);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildShieldIcon(size),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Acadmix',
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppColors.primaryNavyDeep,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Text(
                    'AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEAB308),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildShieldIcon(double dimension) {
    return Container(
      width: dimension,
      height: dimension,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(dimension * 0.26),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F255C),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: CustomPaint(
          size: Size(dimension * 0.65, dimension * 0.75),
          painter: _AcadmixShieldPainter(),
        ),
      ),
    );
  }
}

class _AcadmixShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Draw Shield Base
    final shieldPath = Path();
    shieldPath.moveTo(w * 0.5, 0);
    shieldPath.lineTo(w, h * 0.2);
    shieldPath.lineTo(w, h * 0.65);
    shieldPath.quadraticBezierTo(w * 0.5, h * 1.02, w * 0.5, h);
    shieldPath.quadraticBezierTo(w * 0.5, h * 1.02, 0, h * 0.65);
    shieldPath.lineTo(0, h * 0.2);
    shieldPath.close();

    final shieldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E3A8A), Color(0xFF0F255C)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(shieldPath, shieldPaint);

    // 2. White Graduation Cap & Academic Crest inside Shield
    final capPath = Path();
    capPath.moveTo(w * 0.5, h * 0.22);
    capPath.lineTo(w * 0.88, h * 0.38);
    capPath.lineTo(w * 0.5, h * 0.54);
    capPath.lineTo(w * 0.12, h * 0.38);
    capPath.close();

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawPath(capPath, whitePaint);

    // Cap pedestal / neck
    final neckPath = Path();
    neckPath.moveTo(w * 0.34, h * 0.48);
    neckPath.lineTo(w * 0.66, h * 0.48);
    neckPath.lineTo(w * 0.72, h * 0.78);
    neckPath.lineTo(w * 0.28, h * 0.78);
    neckPath.close();

    canvas.drawPath(neckPath, whitePaint);

    // 3. Tassel (Gold)
    final tasselPaint = Paint()
      ..color = const Color(0xFFEAB308)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.78, h * 0.42),
      Offset(w * 0.78, h * 0.58),
      tasselPaint,
    );

    // 4. Growth Trend Arrow (Teal) crossing the shield
    final trendPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..style = PaintingStyle.fill;

    final trendPoints = [
      Offset(w * 0.16, h * 0.72),
      Offset(w * 0.38, h * 0.60),
      Offset(w * 0.55, h * 0.66),
      Offset(w * 0.80, h * 0.46),
    ];

    for (int i = 0; i < trendPoints.length - 1; i++) {
      canvas.drawLine(trendPoints[i], trendPoints[i + 1], trendPaint);
      canvas.drawCircle(trendPoints[i], 2.2, dotPaint);
    }
    // Arrow head
    final head1 = Offset(trendPoints.last.dx - 4, trendPoints.last.dy + 1);
    final head2 = Offset(trendPoints.last.dx - 1, trendPoints.last.dy + 5);
    canvas.drawLine(trendPoints.last, head1, trendPaint);
    canvas.drawLine(trendPoints.last, head2, trendPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

