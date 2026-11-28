import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/auth/user_model.dart';
import 'package:frontend/widgets/common/user_account_menu.dart';
import 'package:frontend/widgets/navigation/web_navbar.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const adminUser = UserModel(
    id: 'user-1',
    email: 'marcelson.rebato@csucc.edu.ph',
    firstName: 'MARC',
    lastName: 'ELSON REBATO',
    role: 'admin',
    isAdmin: true,
  );

  testWidgets(
    'WebNavbar renders monochrome trigger pill and right-aligned popover',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool dashboardTapped = false;
      bool homeTapped = false;
      bool signOutTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: WebNavbar(
                user: adminUser,
                isLight: true,
                onGetStarted: () {},
                onLogIn: () {},
                onDashboard: () => dashboardTapped = true,
                onHome: () => homeTapped = true,
                onSignOut: () => signOutTapped = true,
              ),
            ),
          ),
        ),
      );

      // Trigger pill shows first name and single avatar initial (M)
      expect(find.text('MARC'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);

      final triggerRect = tester.getRect(find.byType(UserAccountMenu));
      expect(triggerRect.height, 38);

      // Open popover
      await tester.tap(find.text('MARC'));
      await tester.pumpAndSettle();

      // Popover container is 248px wide, right-aligned flush, 8px below trigger
      final popoverFinder = find.byKey(const Key('user_account_popover'));
      expect(popoverFinder, findsOneWidget);
      final popoverRect = tester.getRect(popoverFinder);
      expect(popoverRect.width, 248);
      expect(popoverRect.right, closeTo(triggerRect.right, 0.5));
      expect(popoverRect.top, closeTo(triggerRect.bottom + 8.0, 0.5));

      // Header has clean title-case name, email, and NO duplicate 'M' avatar
      expect(find.text('Marc Elson Rebato'), findsOneWidget);
      expect(find.text('marcelson.rebato@csucc.edu.ph'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);

      // Menu items appear
      expect(find.text('Admin Console'), findsOneWidget);
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Home Page'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);

      // Tap Admin Console
      await tester.tap(find.byKey(const Key('navbar_menu_admin_console')));
      await tester.pumpAndSettle();
      expect(dashboardTapped, isTrue);
      expect(popoverFinder, findsNothing);

      // Re-open and tap Home Page
      await tester.tap(find.text('MARC'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('navbar_menu_home')));
      await tester.pumpAndSettle();
      expect(homeTapped, isTrue);

      // Re-open and tap Sign out
      await tester.tap(find.text('MARC'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('navbar_menu_sign_out')));
      await tester.pumpAndSettle();
      expect(signOutTapped, isTrue);
    },
  );
}
