import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/controllers/auth/auth_controller.dart';
import 'package:frontend/controllers/classification/classification_controller.dart';
import 'package:frontend/models/auth/user_model.dart';
import 'package:frontend/models/classification/classification_result.dart';
import 'package:frontend/services/auth/auth_service.dart';
import 'package:frontend/services/auth/google_sign_in_service.dart';
import 'package:frontend/services/classification/classification_service.dart';
import 'package:frontend/services/storage/guest_history_cache.dart';
import 'package:frontend/widgets/common/notification_bell_button.dart';
import 'package:frontend/widgets/common/sariwa_toast.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAuthRepo extends Fake implements AuthService {
  @override
  Future<UserModel?> getProfile() async => null;
}

class _FakeGoogleSignIn extends Fake implements GoogleSignInService {
  @override
  Stream<Null> get onCurrentUserChanged => const Stream.empty();
}

class _FakeClassificationRepo extends Fake implements ClassificationService {
  @override
  Future<List<ClassificationResult>> fetchHistory() async => [
        ClassificationResult(
          scanId: 42,
          label: 'Not Fresh',
          confidence: 0.91,
          regionType: 'eye',
          createdAt: DateTime.now(),
        ),
      ];
}

class _FakeGuestCache extends Fake implements GuestHistoryCache {
  @override
  Future<List<ClassificationResult>> getCachedHistory() async => [
        ClassificationResult(
          scanId: 42,
          label: 'Not Fresh',
          confidence: 0.91,
          regionType: 'eye',
          createdAt: DateTime.now(),
        ),
      ];
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('SariwaToast renders modern monochrome card and dismisses', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  SariwaToast.success(
                    context,
                    'Scan saved to history.',
                    title: 'Freshness Verified',
                  );
                },
                child: const Text('Trigger Toast'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger Toast'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sariwa_toast_card')), findsOneWidget);
    expect(find.text('Freshness Verified'), findsOneWidget);
    expect(find.text('Scan saved to history.'), findsOneWidget);

    // Dismiss via timer
    await tester.pump(const Duration(seconds: 4));
    expect(find.byKey(const Key('sariwa_toast_card')), findsNothing);
  });

  testWidgets('NotificationBellButton opens popover and marks items read', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authController = AuthController(
      repository: _FakeAuthRepo(),
      googleService: _FakeGoogleSignIn(),
    );
    authController.continueAsGuest();

    final classController = ClassificationController(
      _FakeClassificationRepo(),
      isAuthenticated: false,
      guestCache: _FakeGuestCache(),
    );
    classController.state = classController.state.copyWith(
      history: [
        ClassificationResult(
          scanId: 42,
          label: 'Not Fresh',
          confidence: 0.91,
          regionType: 'eye',
          createdAt: DateTime.now(),
        ),
      ],
    );

    String? navigatedTarget;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((ref) => authController),
          classificationControllerProvider.overrideWith(
            (ref) => classController,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: NotificationBellButton(
                  onNavigate: (target) => navigatedTarget = target,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    authController.continueAsGuest();
    await tester.pumpAndSettle();

    // Unread badge shows 2 (Guest Session Active + Not Fresh Detected)
    expect(find.text('2'), findsOneWidget);

    // Open notification popover
    await tester.tap(find.byType(NotificationBellButton));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('notification_popover')), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Not Fresh Detected (EYE)'), findsOneWidget);
    expect(find.text('Guest Session Active'), findsOneWidget);

    // Tap "Mark all read"
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.text('Mark all read'), findsNothing);

    // Tap notification item to navigate
    await tester.tap(find.text('Not Fresh Detected (EYE)'));
    await tester.pumpAndSettle();
    expect(navigatedTarget, 'History');
    expect(find.byKey(const Key('notification_popover')), findsNothing);
  });
}
