import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class FindxBackground extends StatelessWidget {
  final Widget child;

  const FindxBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.bgTop,
            AppColors.bgMid1,
            AppColors.bgMid2,
            AppColors.bgBottom,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StarPainter(),
              ),
            ),
          ),
          Positioned(
            left: -80,
            right: -80,
            bottom: -60,
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.6);

    final stars = <Offset>[
      Offset(size.width * 0.18, size.height * 0.12),
      Offset(size.width * 0.35, size.height * 0.18),
      Offset(size.width * 0.60, size.height * 0.10),
      Offset(size.width * 0.78, size.height * 0.16),
      Offset(size.width * 0.87, size.height * 0.24),
      Offset(size.width * 0.22, size.height * 0.28),
      Offset(size.width * 0.52, size.height * 0.22),
    ];

    for (final s in stars) {
      canvas.drawCircle(s, 1.6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}