import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/widgets/common/sariwa_skeleton.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('DetectingEyesSkeletonCard renders status and skeleton items', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: DetectingEyesSkeletonCard(),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('detecting_eyes_skeleton_card')), findsOneWidget);
    expect(find.text('Detecting Tilapia eyes...'), findsOneWidget);
    expect(
      find.text('Locating eye regions & verifying input quality'),
      findsOneWidget,
    );
    expect(find.byType(SariwaSkeletonBox), findsNWidgets(4));
  });

  testWidgets(
    'RecentScansSkeletonList and AdminOverviewSkeleton render cleanly with disableAnimations',
    (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    RecentScansSkeletonList(count: 3),
                    SizedBox(height: 24),
                    AdminOverviewSkeleton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recent_scans_skeleton')), findsOneWidget);
      expect(find.byKey(const Key('admin_overview_skeleton')), findsOneWidget);
    },
  );
}
