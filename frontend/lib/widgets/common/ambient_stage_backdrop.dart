import 'package:material_ui/material_ui.dart';

/// Radial-masked monochrome dot-grid backdrop used behind hero and sign-in stages.
class MonochromeDotGrid extends StatelessWidget {
  final double spacing;
  final double dotRadius;
  final Color color;
  final double maskRadius;
  final List<double> maskStops;

  const MonochromeDotGrid({
    super.key,
    this.spacing = 20.0,
    this.dotRadius = 1.15,
    this.color = const Color(0x0A000000),
    this.maskRadius = 0.60,
    this.maskStops = const [0.0, 0.55, 1.0],
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ShaderMask(
        shaderCallback: (bounds) => RadialGradient(
          center: Alignment.center,
          radius: maskRadius,
          colors: const [
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: maskStops,
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: CustomPaint(
          painter: _DotGridPainter(
            spacing: spacing,
            dotRadius: dotRadius,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final double spacing;
  final double dotRadius;
  final Color color;

  const _DotGridPainter({
    required this.spacing,
    required this.dotRadius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (double y = spacing / 2; y < size.height; y += spacing) {
      for (double x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.spacing != spacing ||
      oldDelegate.dotRadius != dotRadius ||
      oldDelegate.color != color;
}
