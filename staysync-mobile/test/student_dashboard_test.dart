import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/auth/screens/login_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/features/student/widgets/quick_services_grid.dart';

void main() {
  Widget buildDashboardApp() {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: const StudentDashboard(),
    );
  }

  group('StudentDashboard Phase 2 UI & Navigation', () {
    testWidgets(
      'renders header, gatepass card, 6 services, and sample notices',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDashboardApp());

        // Header & branding
        expect(find.text('StaySync'), findsOneWidget);
        expect(find.text('Hello, Student!'), findsOneWidget);
        expect(find.text('Welcome to your hostel dashboard.'), findsOneWidget);
        expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
        expect(find.byIcon(Icons.person_outline), findsAtLeastNWidgets(1));

        // Gatepass Status Card
        expect(find.text('Gatepass Status'), findsOneWidget);
        expect(find.text('No Active Gatepass'), findsOneWidget);
        expect(find.text('Inactive'), findsOneWidget);
        expect(find.textContaining('4:30 PM – 6:30 PM'), findsOneWidget);
        expect(find.text('Request Extended Gatepass'), findsOneWidget);

        // Quick Services (6 cards)
        expect(find.text('Quick Services'), findsOneWidget);
        expect(find.text('Request Gatepass'), findsOneWidget);
        expect(find.text('Request Time Extension'), findsOneWidget);
        expect(find.text('Submit Complaint'), findsOneWidget);
        expect(find.text('Messages'), findsAtLeastNWidgets(1));
        expect(find.text('My Gatepass History'), findsOneWidget);
        expect(find.text('Warden Availability'), findsOneWidget);

        // Sample Announcements
        await tester.scrollUntilVisible(
          find.text('Important Hostel Announcement'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Hostel Announcements'), findsOneWidget);
        expect(find.text('Sample Data'), findsOneWidget);
        expect(find.text('Hostel Maintenance Notice'), findsOneWidget);
        expect(find.text('Mess Timing Update'), findsOneWidget);
        expect(find.text('Important Hostel Announcement'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping notification and unfinished services shows Coming Soon',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDashboardApp());

        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Notifications center coming soon!'), findsOneWidget);

        await tester.ensureVisible(find.text('Warden Availability'));
        await tester.tap(find.text('Warden Availability'));
        await tester.pumpAndSettle();
        expect(
          find.text('Warden availability schedule is coming soon.'),
          findsOneWidget,
        );

        final messagesCard = find.descendant(
          of: find.byType(QuickServicesGrid),
          matching: find.text('Messages'),
        );
        await tester.ensureVisible(messagesCard);
        await tester.tap(messagesCard);
        await tester.pumpAndSettle();
        expect(
          find.text('Student-warden messaging is coming soon.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'bottom navigation switches between Home, Services, Messages, and Profile',
      (WidgetTester tester) async {
        await tester.pumpWidget(buildDashboardApp());

        final navBar = find.byType(NavigationBar);
        expect(navBar, findsOneWidget);

        // Switch to Services
        await tester.tap(
          find.descendant(of: navBar, matching: find.text('Services')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hostel Services'), findsOneWidget);
        expect(find.text('Warden Availability'), findsOneWidget);

        // Switch to Messages
        await tester.tap(
          find.descendant(of: navBar, matching: find.text('Messages')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Coming Soon'), findsOneWidget);

        // Switch to Profile
        await tester.tap(
          find.descendant(of: navBar, matching: find.text('Profile')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Student Profile'), findsOneWidget);
        expect(find.text('Sign Out'), findsOneWidget);

        // Switch back to Home
        await tester.tap(
          find.descendant(of: navBar, matching: find.text('Home')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hello, Student!'), findsOneWidget);
      },
    );

    testWidgets('Sign Out on Profile tab navigates back to LoginScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildDashboardApp());

      final navBar = find.byType(NavigationBar);
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Profile')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(StudentDashboard), findsNothing);
    });
  });
}
