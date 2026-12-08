import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/auth/screens/login_screen.dart';
import 'package:staysync_mobile/features/warden/screens/warden_dashboard.dart';
import 'package:staysync_mobile/features/warden/screens/warden_gatepass_approvals_screen.dart';
import 'package:staysync_mobile/services/gatepass_store.dart';

void main() {
  Widget buildWardenApp(Widget child) {
    return MaterialApp(theme: AppTheme.lightTheme, home: child);
  }

  group('Phase 4 Step 2 Warden Dashboard UI', () {
    testWidgets('renders header, summary cards, and all 4 tool cards', (
      WidgetTester tester,
    ) async {
      final store = GatepassStore();
      await tester.pumpWidget(buildWardenApp(WardenDashboard(store: store)));

      expect(find.text('StaySync'), findsOneWidget);
      expect(find.text('Hello, Warden!'), findsOneWidget);
      expect(
        find.text('Manage hostel operations and resident requests.'),
        findsOneWidget,
      );
      expect(find.text('Warden Portal Ready'), findsOneWidget);

      // Summary cards (1 sample pending out of 3 sample requests)
      expect(find.text('Pending Gatepasses'), findsOneWidget);
      expect(find.text('Total Gatepass Requests'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      // Tool cards
      expect(find.text('Warden Tools'), findsOneWidget);
      expect(find.text('Gatepass Approvals'), findsOneWidget);
      expect(find.text('Complaints'), findsOneWidget);
      expect(find.text('Post Notice'), findsOneWidget);
      expect(find.text('Residents'), findsOneWidget);

      // Live update when a student submits a new pending request
      store.submitRequest(
        destination: 'Library',
        reason: 'Extended project work',
        departureAt: DateTime(2026, 12, 12, 17, 0),
        expectedReturnAt: DateTime(2026, 12, 12, 22, 0),
      );
      await tester.pump();

      expect(find.text('2'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('shows Coming Soon for Residents and Notifications', (
      WidgetTester tester,
    ) async {
      final store = GatepassStore();
      await tester.pumpWidget(buildWardenApp(WardenDashboard(store: store)));

      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Notifications feature coming soon!'), findsOneWidget);

      await tester.ensureVisible(find.text('Residents'));
      await tester.tap(find.text('Residents'));
      await tester.pumpAndSettle();
      expect(
        find.text('Hostel residents directory is coming soon!'),
        findsOneWidget,
      );
    });

    testWidgets('opens Gatepass Approvals screen on tap', (
      WidgetTester tester,
    ) async {
      final store = GatepassStore();
      await tester.pumpWidget(buildWardenApp(WardenDashboard(store: store)));

      await tester.ensureVisible(find.text('Gatepass Approvals'));
      await tester.tap(find.text('Gatepass Approvals'));
      await tester.pumpAndSettle();

      expect(find.byType(WardenGatepassApprovalsScreen), findsOneWidget);
      expect(find.text('SAMPLE-GP-103'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
    });

    testWidgets('Sign Out returns to LoginScreen', (WidgetTester tester) async {
      final store = GatepassStore();
      await tester.pumpWidget(buildWardenApp(WardenDashboard(store: store)));

      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(WardenDashboard), findsNothing);
    });
  });
}
