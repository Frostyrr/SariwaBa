import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../constants/theme/app_typography.dart';

/// Monochrome shimmer skeleton block aligned with SariwaBa's
/// "95% Monochrome + 5% Surgical Teal" design system.
///
/// Supports [sequenceIndex] to create a sequential wave across stacked items,
/// and respects `MediaQuery.disableAnimations` so widget tests stay deterministic.
class SariwaSkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;
  final int sequenceIndex;

  const SariwaSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.sequenceIndex = 0,
  });

  @override
  State<SariwaSkeletonBox> createState() => _SariwaSkeletonBoxState();
}

class _SariwaSkeletonBoxState extends State<SariwaSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (disableAnimations) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: const Color(0xFFEAEAEF),
          borderRadius: widget.borderRadius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final phase = (_controller.value - widget.sequenceIndex * 0.14) % 1.0;
        final wave = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);
        final color = Color.lerp(
          const Color(0xFFEBEBEF),
          const Color(0xFFF6F6F8),
          wave,
        )!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: widget.borderRadius,
          ),
        );
      },
    );
  }
}

/// Staggered entrance wrapper for sequential skeleton items so each section
/// appears in sequence rather than popping in all at once.
class SequentialSkeletonReveal extends StatefulWidget {
  final int index;
  final Widget child;

  const SequentialSkeletonReveal({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<SequentialSkeletonReveal> createState() =>
      _SequentialSkeletonRevealState();
}

class _SequentialSkeletonRevealState extends State<SequentialSkeletonReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final delayMs = widget.index * 70;
    const activeMs = 260;
    final totalMs = delayMs + activeMs;

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    final start = totalMs > 0 ? (delayMs / totalMs).clamp(0.0, 0.85) : 0.0;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 6),
      end: Offset.zero,
    ).animate(curved);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(offset: _slide.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// Proper loading state card when the app is in the "Detecting..." (`isFindingEyes`)
/// stage: displays a crisp status header plus sequential skeleton placeholders
/// for the eye crop filmstrip and inspection readiness bar.
class DetectingEyesSkeletonCard extends StatelessWidget {
  const DetectingEyesSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('detecting_eyes_skeleton_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detecting Tilapia eyes...',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                        color: Color(0xFF111111),
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'Locating eye regions & verifying input quality',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Sequential skeleton placeholders for proposed eye crops
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                Expanded(
                  child: SequentialSkeletonReveal(
                    index: i,
                    child: SariwaSkeletonBox(
                      height: 52,
                      sequenceIndex: i,
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                    ),
                  ),
                ),
                if (i < 2) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SequentialSkeletonReveal(
            index: 3,
            child: SariwaSkeletonBox(
              height: 10,
              sequenceIndex: 3,
              borderRadius: const BorderRadius.all(Radius.circular(999)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sequential skeleton rows for the Recent Scans card while history loads.
class RecentScansSkeletonList extends StatelessWidget {
  final int count;

  const RecentScansSkeletonList({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('recent_scans_skeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < count; i++) ...[
          SequentialSkeletonReveal(
            index: i,
            child: Row(
              children: [
                SariwaSkeletonBox(
                  width: 44,
                  height: 44,
                  sequenceIndex: i,
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SariwaSkeletonBox(
                        width: 120,
                        height: 13,
                        sequenceIndex: i,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(6)),
                      ),
                      const SizedBox(height: 6),
                      SariwaSkeletonBox(
                        width: 82,
                        height: 11,
                        sequenceIndex: i + 1,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(6)),
                      ),
                    ],
                  ),
                ),
                SariwaSkeletonBox(
                  width: 58,
                  height: 24,
                  sequenceIndex: i + 1,
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                ),
              ],
            ),
          ),
          if (i < count - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// Sequential skeleton layout for the Admin Console while dashboard stats load.
class AdminOverviewSkeleton extends StatelessWidget {
  const AdminOverviewSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('admin_overview_skeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SequentialSkeletonReveal(
          index: 0,
          child: Row(
            children: [
              Expanded(
                child: SariwaSkeletonBox(
                  height: 108,
                  sequenceIndex: 0,
                  borderRadius: const BorderRadius.all(Radius.circular(16)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SariwaSkeletonBox(
                  height: 108,
                  sequenceIndex: 1,
                  borderRadius: const BorderRadius.all(Radius.circular(16)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < 3; i++) ...[
          SequentialSkeletonReveal(
            index: i + 2,
            child: SariwaSkeletonBox(
              height: 54,
              sequenceIndex: i + 2,
              borderRadius: const BorderRadius.all(Radius.circular(12)),
            ),
          ),
          if (i < 2) const SizedBox(height: 10),
        ],
      ],
    );
  }
}
