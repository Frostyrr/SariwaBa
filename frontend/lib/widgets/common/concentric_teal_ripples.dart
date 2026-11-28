import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Animated concentric surgical-teal (`#0D9488`) ripple rings used behind
/// 3D device mockups on both web and mobile.
///
/// Respects `MediaQuery.disableAnimationsOf(context)` and cleans up its
/// `AnimationController` automatically.
class ConcentricTealRipples extends StatefulWidget {
  final double outerSize;
  final double middleSize;
  final double innerSize;
  final Offset parallaxOffset;
  final double outerHoverScale;
  final Color color;

  const ConcentricTealRipples({
    super.key,
    required this.outerSize,
    required this.middleSize,
    required this.innerSize,
    this.parallaxOffset = Offset.zero,
    this.outerHoverScale = 1.0,
    this.color = const Color(0xFF0D9488),
  });

  @override
  State<ConcentricTealRipples> createState() => _ConcentricTealRipplesState();
}

class _ConcentricTealRipplesState extends State<ConcentricTealRipples>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _wave(double t, double phase) {
    // Smooth 0..1 sine wave offset by phase
    return 0.5 - 0.5 * math.cos(2 * math.pi * ((t + phase) % 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    Widget buildRings(double t) {
      final innerWave = disableAnimations ? 0.0 : _wave(t, 0.0);
      final middleWave = disableAnimations ? 0.0 : _wave(t, 0.22);
      final outerWave = disableAnimations ? 0.0 : _wave(t, 0.44);

      final innerScale = 1.0 + innerWave * 0.045;
      final middleScale = 1.0 + middleWave * 0.055;
      final outerScale = (1.0 + outerWave * 0.065) * widget.outerHoverScale;

      final innerAlpha = (0.14 - innerWave * 0.025).clamp(0.08, 0.16);
      final middleAlpha = (0.09 - middleWave * 0.02).clamp(0.05, 0.11);
      final outerAlpha = (0.05 - outerWave * 0.015).clamp(0.025, 0.065);

      return Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.scale(
            scale: outerScale,
            child: Container(
              width: widget.outerSize,
              height: widget.outerSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: outerAlpha),
              ),
            ),
          ),
          Transform.scale(
            scale: middleScale,
            child: Container(
              width: widget.middleSize,
              height: widget.middleSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: middleAlpha),
              ),
            ),
          ),
          Transform.scale(
            scale: innerScale,
            child: Container(
              width: widget.innerSize,
              height: widget.innerSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: innerAlpha),
              ),
            ),
          ),
        ],
      );
    }

    return RepaintBoundary(
      child: IgnorePointer(
        child: Transform.translate(
          offset: widget.parallaxOffset,
          child: disableAnimations
              ? buildRings(0.0)
              : AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => buildRings(_controller.value),
                ),
        ),
      ),
    );
  }
}
