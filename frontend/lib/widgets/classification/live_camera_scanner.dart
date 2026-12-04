import 'dart:async';

import 'package:camera/camera.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/theme/app_colors.dart';
import '../../models/classification/classification_result.dart';
import '../../services/classification/classification_service.dart';

/// Final locked capture produced when consecutive live frames agree.
class LockedLiveScan {
  final String label;
  final double confidence;
  final String regionType;
  final Uint8List cropBytes;

  const LockedLiveScan({
    required this.label,
    required this.confidence,
    required this.regionType,
    required this.cropBytes,
  });

  bool get isFresh => label.toLowerCase() == 'fresh';
}

/// Pure temporal smoother requiring [requiredStreak] consecutive agreeing frames
/// above [minConfidence] before marking a live freshness verdict as verified.
class LiveStabilityTracker {
  final int requiredStreak;
  final double minConfidence;

  String? _lastLabel;
  int _streak = 0;
  double _bestConfidence = 0.0;
  Uint8List? _bestCropBytes;
  String _bestRegionType = 'eye';

  LiveStabilityTracker({
    this.requiredStreak = 3,
    this.minConfidence = 0.60,
  });

  int get streak => _streak;
  String? get activeLabel => _lastLabel;
  bool get isVerified => _streak >= requiredStreak && _bestCropBytes != null;

  void reset() {
    _lastLabel = null;
    _streak = 0;
    _bestConfidence = 0.0;
    _bestCropBytes = null;
    _bestRegionType = 'eye';
  }

  /// Records a single frame analysis result.
  /// Returns a [LockedLiveScan] once [requiredStreak] consecutive frames agree.
  LockedLiveScan? record(LiveFrameResult result) {
    final conf = result.confidence ?? 0.0;
    final primary = result.primaryDetection;
    if (!result.isClassified ||
        conf < minConfidence ||
        primary == null ||
        primary.cropBytes.isEmpty) {
      reset();
      return null;
    }

    final label = result.label!;
    if (_lastLabel == label) {
      _streak += 1;
      if (conf >= _bestConfidence) {
        _bestConfidence = conf;
        _bestCropBytes = primary.cropBytes;
        _bestRegionType = result.regionType ?? primary.regionType;
      }
    } else {
      _lastLabel = label;
      _streak = 1;
      _bestConfidence = conf;
      _bestCropBytes = primary.cropBytes;
      _bestRegionType = result.regionType ?? primary.regionType;
    }

    if (_streak >= requiredStreak && _bestCropBytes != null) {
      return LockedLiveScan(
        label: label,
        confidence: _bestConfidence,
        regionType: _bestRegionType,
        cropBytes: _bestCropBytes!,
      );
    }
    return null;
  }
}

/// Continuous real-time multi-fish YOLO detection + freshness classification HUD.
/// Stays live while panning across one or multiple tilapia, and saves to Scan
/// History only when the user taps "Save Snapshot".
class LiveCameraScanner extends ConsumerStatefulWidget {
  final AnatomicalRegion selectedRegion;
  final ValueChanged<AnatomicalRegion> onRegionChanged;
  final void Function(Uint8List cropBytes, String regionType) onScanLocked;
  final void Function(Uint8List fullFrameBytes, String regionType)?
      onRawCaptureFallback;
  final VoidCallback onClose;
  final bool fullScreen;

  const LiveCameraScanner({
    super.key,
    required this.selectedRegion,
    required this.onRegionChanged,
    required this.onScanLocked,
    this.onRawCaptureFallback,
    required this.onClose,
    this.fullScreen = false,
  });

  @override
  ConsumerState<LiveCameraScanner> createState() => _LiveCameraScannerState();
}

class _LiveCameraScannerState extends ConsumerState<LiveCameraScanner>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  bool _isInitializing = true;
  String? _initError;
  bool _torchOn = false;
  bool _inFlight = false;
  bool _isSaving = false;
  Timer? _pollTimer;

  final LiveStabilityTracker _tracker = LiveStabilityTracker(
    requiredStreak: 3,
    minConfidence: 0.60,
  );
  LiveFrameResult? _latestResult;
  LockedLiveScan? _verifiedSnapshot;
  LockedLiveScan? _lastGoodCrop;
  DateTime? _lastGoodCropAt;
  String _statusMessage = 'Point camera at Tilapia eye(s) or exposed gill...';

  static const Duration _pollInterval = Duration(milliseconds: 750);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void didUpdateWidget(covariant LiveCameraScanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRegion != widget.selectedRegion) {
      _tracker.reset();
      _verifiedSnapshot = null;
      _lastGoodCrop = null;
      _lastGoodCropAt = null;
      if (mounted) {
        setState(() {
          _latestResult = null;
          _statusMessage = _defaultPromptForRegion(widget.selectedRegion);
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _stopPolling();
    } else if (state == AppLifecycleState.resumed && !_isSaving) {
      _startPolling();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopPolling();
    _cameraController?.dispose();
    super.dispose();
  }

  String _defaultPromptForRegion(AnatomicalRegion region) {
    switch (region) {
      case AnatomicalRegion.eye:
        return 'Point at one or more Tilapia eyes...';
      case AnatomicalRegion.gill:
        return 'Center the exposed gill inside the frame...';
      case AnatomicalRegion.auto:
        return 'Point camera at Tilapia eye(s) or exposed gill...';
    }
  }

  Future<void> _initializeCamera() async {
    setState(() {
      _isInitializing = true;
      _initError = null;
    });

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _initError = 'No camera detected on this device.';
        });
        return;
      }

      final preferred = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        preferred,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await controller.initialize();
      if (!kIsWeb) {
        try {
          await controller.setFlashMode(FlashMode.off);
        } catch (_) {}
      }

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isInitializing = false;
        _statusMessage = _defaultPromptForRegion(widget.selectedRegion);
      });
      _startPolling();
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _initError = e.description?.isNotEmpty == true
            ? e.description!
            : 'Camera access was denied or unavailable. Use Photo Upload instead.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _initError = kIsWeb
            ? 'Live camera requires HTTPS (or localhost) and camera permission. Use Photo Upload instead.'
            : 'Unable to start live camera preview. Use Photo Upload instead.';
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _sampleFrame());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _toggleTorch() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || kIsWeb) return;
    final next = !_torchOn;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _torchOn = next);
    } catch (_) {}
  }

  Future<void> _sampleFrame() async {
    final controller = _cameraController;
    if (_inFlight ||
        _isSaving ||
        !mounted ||
        controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }

    final service = ref.read(classificationServiceProvider);
    if (service is! LiveFrameService) return;
    final liveService = service as LiveFrameService;

    _inFlight = true;
    try {
      final shot = await controller.takePicture();
      final bytes = await shot.readAsBytes();
      if (!mounted || _isSaving) return;

      final result = await liveService.analyzeLiveFrame(
        bytes: bytes,
        filename: 'live_frame.jpg',
        regionType: widget.selectedRegion.apiValue,
      );
      if (!mounted || _isSaving) return;

      final wasVerified = _tracker.isVerified;
      final locked = _tracker.record(result);
      if (locked != null) {
        _verifiedSnapshot = locked;
        if (!wasVerified) {
          HapticFeedback.lightImpact();
        }
      } else if (!result.isClassified) {
        _verifiedSnapshot = null;
      }

      if (result.isClassified && result.primaryDetection != null) {
        final primary = result.primaryDetection!;
        _lastGoodCrop = LockedLiveScan(
          label: primary.label,
          confidence: primary.confidence,
          regionType: result.regionType ?? primary.regionType,
          cropBytes: primary.cropBytes,
        );
        _lastGoodCropAt = DateTime.now();
      }

      setState(() {
        _latestResult = result;
        _statusMessage = _buildHudStatus(result);
      });
    } catch (_) {
      // Ignore transient capture glitches during live preview
    } finally {
      _inFlight = false;
    }
  }

  String _buildHudStatus(LiveFrameResult result) {
    if (!result.isClassified) {
      if (result.fishBoxes.isNotEmpty) {
        return 'Move slightly closer to the eye';
      }
      return result.guidanceMessage ??
          _defaultPromptForRegion(widget.selectedRegion);
    }

    final dets = result.detections;
    if (dets.length > 1) {
      final freshCnt = dets.where((d) => d.isFresh).length;
      final nfCnt = dets.length - freshCnt;
      if (nfCnt == 0) return '$freshCnt Fresh';
      if (freshCnt == 0) return '$nfCnt Not Fresh';
      return '$freshCnt Fresh · $nfCnt Not Fresh';
    }

    final pct = ((result.confidence ?? 0) * 100).toStringAsFixed(0);
    return '${result.label} · $pct%';
  }

  Future<void> _saveSnapshotNow() async {
    final controller = _cameraController;
    if (_isSaving ||
        controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }

    setState(() => _isSaving = true);
    _stopPolling();
    HapticFeedback.mediumImpact();

    // Prefer the highest-confidence verified crop already validated by Model A
    final best = _verifiedSnapshot;
    if (best != null) {
      widget.onScanLocked(best.cropBytes, best.regionType);
      return;
    }

    final existing = _latestResult?.primaryDetection;
    if (_latestResult?.isClassified == true && existing != null) {
      widget.onScanLocked(
        existing.cropBytes,
        _latestResult!.regionType ?? existing.regionType,
      );
      return;
    }

    // Also reuse a recent (< 3s) good eye crop if 1 transient frame flickered while tapping
    if (_lastGoodCrop != null &&
        _lastGoodCropAt != null &&
        DateTime.now().difference(_lastGoodCropAt!) <=
            const Duration(seconds: 3)) {
      widget.onScanLocked(
        _lastGoodCrop!.cropBytes,
        _lastGoodCrop!.regionType,
      );
      return;
    }

    try {
      final shot = await controller.takePicture();
      final bytes = await shot.readAsBytes();
      if (!mounted) return;
      final fallback = widget.onRawCaptureFallback ?? widget.onScanLocked;
      fallback(bytes, widget.selectedRegion.apiValue);
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        _startPolling();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.fullScreen) {
      return Material(
        color: const Color(0xFF07131A),
        child: _buildBody(context),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A1922),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: SariwaColors.brandPrimary.withValues(alpha: 0.35),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: AspectRatio(
          aspectRatio: kIsWeb ? 4 / 3 : 3 / 4,
          child: _buildBody(context),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isInitializing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
            SizedBox(height: 12),
            Text(
              'Starting camera...',
              style: TextStyle(color: Colors.white70, fontSize: 13.5),
            ),
          ],
        ),
      );
    }

    if (_initError != null || _cameraController == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.videocam_circle,
                color: Colors.white54,
                size: 46,
              ),
              const SizedBox(height: 12),
              Text(
                _initError ?? 'Camera unavailable.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: widget.onClose,
                icon: const Icon(CupertinoIcons.photo, size: 16),
                label: const Text('Back to Photo Upload'),
              ),
            ],
          ),
        ),
      );
    }

    final detections = _latestResult?.detections ?? const <LiveFrameDetection>[];
    final fishBoxes = _latestResult?.fishBoxes ?? const <Rect>[];
    final hasLiveVerdict = _latestResult?.isClassified == true;
    final primaryIsFresh = _latestResult?.isFresh == true;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Edge-to-edge live camera preview
        FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _cameraController!.value.previewSize?.height ?? 640,
            height: _cameraController!.value.previewSize?.width ?? 480,
            child: CameraPreview(_cameraController!),
          ),
        ),

        // 2. Real-time bounding boxes + center framing brackets
        IgnorePointer(
          child: CustomPaint(
            painter: _LiveYoloOverlayPainter(
              detections: detections,
              fishBoxes: fishBoxes,
              showCenterGuide: widget.selectedRegion == AnatomicalRegion.gill ||
                  (detections.isEmpty && fishBoxes.isEmpty),
            ),
          ),
        ),

        // 3. Subtle top gradient scrim + minimal top bar (Live, Torch, Close)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.48),
                  Colors.transparent,
                ],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Live',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!kIsWeb) ...[
                          _CircleIconOverlayButton(
                            icon: _torchOn
                                ? CupertinoIcons.bolt_fill
                                : CupertinoIcons.bolt_slash,
                            tooltip: _torchOn ? 'Turn off flash' : 'Flash',
                            active: _torchOn,
                            onTap: _toggleTorch,
                          ),
                          const SizedBox(width: 10),
                        ],
                        _CircleIconOverlayButton(
                          icon: CupertinoIcons.xmark,
                          tooltip: 'Close',
                          onTap: widget.onClose,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 4. Subtle bottom gradient scrim + native camera control dock
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.72),
                  Colors.black.withValues(alpha: 0.28),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.62, 1.0],
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Single-line floating status pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: hasLiveVerdict
                            ? (primaryIsFresh
                                ? const Color(0xFF065F46).withValues(alpha: 0.85)
                                : const Color(0xFF991B1B).withValues(alpha: 0.85))
                            : Colors.black.withValues(alpha: 0.52),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: hasLiveVerdict
                              ? (primaryIsFresh
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFFF87171))
                              : Colors.white24,
                        ),
                      ),
                      child: Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Native camera mode selector (Auto · Eye · Gill)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final region in AnatomicalRegion.values) ...[
                          _RegionOverlayChip(
                            label: region == AnatomicalRegion.gill
                                ? 'Gill'
                                : (region == AnatomicalRegion.eye
                                    ? 'Eye'
                                    : 'Auto'),
                            selected: widget.selectedRegion == region,
                            onTap: () => widget.onRegionChanged(region),
                          ),
                          if (region != AnatomicalRegion.values.last)
                            const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Shutter row: balanced left spacer, center circular shutter, right Dashboard pill
                    Row(
                      children: [
                        const Expanded(child: SizedBox.shrink()),
                        Semantics(
                          button: true,
                          label: 'Save snapshot',
                          child: GestureDetector(
                            onTap: _isSaving ? null : _saveSnapshotNow,
                            child: Container(
                              width: 68,
                              height: 68,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isSaving
                                      ? Colors.white54
                                      : Colors.white,
                                ),
                                child: _isSaving
                                    ? const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Color(0xFF07131A),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: widget.fullScreen
                                ? GestureDetector(
                                    onTap: widget.onClose,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: Colors.white24),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Dashboard',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          SizedBox(width: 2),
                                          Icon(
                                            CupertinoIcons.chevron_right,
                                            color: Colors.white70,
                                            size: 13,
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RegionOverlayChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RegionOverlayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? SariwaColors.brandPrimary
              : Colors.black.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? Colors.white : Colors.white30,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _CircleIconOverlayButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _CircleIconOverlayButton({
    required this.icon,
    required this.tooltip,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFD97706)
                : Colors.black.withValues(alpha: 0.6),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white30),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
      ),
    );
  }
}

class _LiveYoloOverlayPainter extends CustomPainter {
  final List<LiveFrameDetection> detections;
  final List<Rect> fishBoxes;
  final bool showCenterGuide;

  const _LiveYoloOverlayPainter({
    required this.detections,
    required this.fishBoxes,
    required this.showCenterGuide,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Subtle center 1:1 framing brackets when searching or in Gill mode
    if (showCenterGuide) {
      final side = (size.shortestSide * 0.64).clamp(120.0, size.shortestSide);
      final rect = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: side,
        height: side,
      );
      final guidePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      const corner = 24.0;
      canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(corner, 0), guidePaint);
      canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, corner), guidePaint);
      canvas.drawLine(rect.topRight, rect.topRight + const Offset(-corner, 0), guidePaint);
      canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, corner), guidePaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(corner, 0), guidePaint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -corner), guidePaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-corner, 0), guidePaint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -corner), guidePaint);
    }

    // 2. Cyan fish-body bounding boxes (YOLO class 0: fish)
    final fishPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    for (final fb in fishBoxes) {
      final box = Rect.fromLTRB(
        fb.left * size.width,
        fb.top * size.height,
        fb.right * size.width,
        fb.bottom * size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(10)),
        fishPaint,
      );
    }

    // 3. Per-fish eye/freshness bounding boxes (YOLO class 1 + Model B verdict)
    for (int i = 0; i < detections.length; i++) {
      final det = detections[i];
      if (det.rect.width >= 0.98 && det.rect.height >= 0.98) continue;

      final box = Rect.fromLTRB(
        det.rect.left * size.width,
        det.rect.top * size.height,
        det.rect.right * size.width,
        det.rect.bottom * size.height,
      );
      final color = det.isFresh
          ? const Color(0xFF10B981)
          : const Color(0xFFEF4444);

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(10)),
        paint,
      );

      // Subtle crosshair dot at detected eye center
      final center = Offset(
        det.eyeCenter.dx * size.width,
        det.eyeCenter.dy * size.height,
      );
      canvas.drawCircle(center, 4.0, Paint()..color = color);
      canvas.drawCircle(
        center,
        7.5,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      final prefix = detections.length > 1 ? '#${i + 1} ' : '';
      final labelText =
          '$prefix${det.label} ${(det.confidence * 100).toStringAsFixed(0)}%';
      _drawTag(canvas, size, box.left, box.top - 24, labelText, color);
    }
  }

  void _drawTag(
    Canvas canvas,
    Size size,
    double rawLeft,
    double rawTop,
    String text,
    Color bgColor,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: ' $text ',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final left = rawLeft.clamp(6.0, (size.width - tp.width - 14).clamp(6.0, size.width));
    final top = rawTop.clamp(6.0, (size.height - tp.height - 10).clamp(6.0, size.height));
    final bgRect = Rect.fromLTWH(left, top, tp.width + 8, tp.height + 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(6)),
      Paint()..color = bgColor.withValues(alpha: 0.92),
    );
    tp.paint(canvas, Offset(bgRect.left + 4, bgRect.top + 2));
  }

  @override
  bool shouldRepaint(covariant _LiveYoloOverlayPainter oldDelegate) {
    return oldDelegate.detections != detections ||
        oldDelegate.fishBoxes != fishBoxes ||
        oldDelegate.showCenterGuide != showCenterGuide;
  }
}
