import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/services/classification/classification_service.dart';
import 'package:frontend/widgets/classification/live_camera_scanner.dart';

LiveFrameResult _classified(String label, double confidence, List<int> bytes) {
  return LiveFrameResult(
    status: 'CLASSIFIED',
    regionType: 'eye',
    label: label,
    confidence: confidence,
    detections: [
      LiveFrameDetection(
        rect: const Rect.fromLTRB(0.2, 0.2, 0.6, 0.6),
        eyeCenter: const Offset(0.4, 0.4),
        regionType: 'eye',
        label: label,
        confidence: confidence,
        cropBytes: Uint8List.fromList(bytes),
      ),
    ],
  );
}

void main() {
  group('LiveStabilityTracker', () {
    test('locks only after 3 consecutive agreeing frames and keeps highest-confidence crop', () {
      final tracker = LiveStabilityTracker(requiredStreak: 3, minConfidence: 0.60);

      expect(tracker.record(_classified('Fresh', 0.78, [1, 2, 3])), isNull);
      expect(tracker.streak, 1);

      expect(tracker.record(_classified('Fresh', 0.94, [9, 9, 9])), isNull);
      expect(tracker.streak, 2);

      final locked = tracker.record(_classified('Fresh', 0.86, [4, 5, 6]));
      expect(locked, isNotNull);
      expect(locked!.label, 'Fresh');
      expect(locked.confidence, closeTo(0.94, 1e-6));
      expect(locked.cropBytes, Uint8List.fromList([9, 9, 9]));
    });

    test('resets streak on guidance frame or label flip', () {
      final tracker = LiveStabilityTracker(requiredStreak: 3, minConfidence: 0.60);

      expect(tracker.record(_classified('Fresh', 0.88, [1])), isNull);
      expect(tracker.record(_classified('Fresh', 0.90, [2])), isNull);
      expect(tracker.streak, 2);

      // Guidance frame breaks streak
      expect(
        tracker.record(
          const LiveFrameResult(
            status: 'GUIDANCE',
            guidanceCode: 'CONTENT_UNCERTAIN',
            guidanceMessage: 'Hold steady.',
          ),
        ),
        isNull,
      );
      expect(tracker.streak, 0);

      // Label flip resets streak to 1 for new label
      expect(tracker.record(_classified('Fresh', 0.85, [3])), isNull);
      expect(tracker.record(_classified('Not Fresh', 0.82, [4])), isNull);
      expect(tracker.streak, 1);
      expect(tracker.activeLabel, 'Not Fresh');
    });

    test('ignores frames below minConfidence floor', () {
      final tracker = LiveStabilityTracker(requiredStreak: 2, minConfidence: 0.60);
      expect(tracker.record(_classified('Fresh', 0.57, [1])), isNull);
      expect(tracker.streak, 0);
    });
  });
}
