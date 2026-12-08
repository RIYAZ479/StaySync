import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/student/screens/gatepass_history_screen.dart';
import 'package:staysync_mobile/features/student/screens/gatepass_request_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/models/gatepass_request.dart';
import 'package:staysync_mobile/services/gatepass_store.dart';

void main() {
  Widget buildApp(Widget child) {
    return MaterialApp(theme: AppTheme.lightTheme, home: child);
  }

  group('Phase 3 Student Gatepass Request Module', () {
    testWidgets('renders GatepassRequestScreen form fields and policy banner', (
      WidgetTester tester,
    ) async {
      final store = GatepassStore();
      await tester.pumpWidget(buildApp(GatepassRequestScreen(store: store)));

      expect(find.text('Request Extended Gatepass'), findsOneWidget);
      expect(find.textContaining('4:30 PM – 6:30 PM'), findsOneWidget);
      expect(find.text('Destination'), findsOneWidget);
      expect(find.text('Reason for outing'), findsOneWidget);
      expect(find.text('Departure date'), findsOneWidget);
      expect(find.text('Departure time'), findsOneWidget);
      expect(find.text('Expected return date'), findsOneWidget);
      expect(find.text('Expected return time'), findsOneWidget);
      expect(find.text('Submit Request'), findsOneWidget);
    });

    testWidgets('shows empty-field validation errors and prevents submission', (
      WidgetTester tester,
    ) async {
      final store = GatepassStore();
      await tester.pumpWidget(buildApp(GatepassRequestScreen(store: store)));

      await tester.ensureVisible(find.text('Submit Request'));
      await tester.tap(find.text('Submit Request'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your destination'), findsOneWidget);
      expect(
        find.text('Please enter the reason for your outing'),
        findsOneWidget,
      );
      expect(find.text('Please select departure date'), findsOneWidget);
      expect(find.text('Please select departure time'), findsOneWidget);
      expect(find.text('Please select expected return date'), findsOneWidget);
      expect(find.text('Please select expected return time'), findsOneWidget);
      expect(store.sessionRequests, isEmpty);
    });

    testWidgets(
      'blocks submission when return date/time is not after departure',
      (WidgetTester tester) async {
        final store = GatepassStore();
        final day = DateTime(2026, 12, 10);

        await tester.pumpWidget(
          buildApp(
            GatepassRequestScreen(
              store: store,
              initialDepartureDate: day,
              initialDepartureTime: const TimeOfDay(hour: 19, minute: 0),
              initialReturnDate: day,
              initialReturnTime: const TimeOfDay(hour: 18, minute: 0),
            ),
          ),
        );

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'City Library');
        await tester.enterText(fields.at(1), 'Evening study session');

        await tester.ensureVisible(find.text('Submit Request'));
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Expected return date and time must be later than departure date and time.',
          ),
          findsOneWidget,
        );
        expect(store.sessionRequests, isEmpty);
      },
    );

    testWidgets(
      'blocks digital gatepass submission for normal 4:30 PM – 6:30 PM outings',
      (WidgetTester tester) async {
        final store = GatepassStore();
        final day = DateTime(2026, 12, 10);

        await tester.pumpWidget(
          buildApp(
            GatepassRequestScreen(
              store: store,
              initialDepartureDate: day,
              initialDepartureTime: const TimeOfDay(hour: 16, minute: 45),
              initialReturnDate: day,
              initialReturnTime: const TimeOfDay(hour: 18, minute: 15),
            ),
          ),
        );

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Local Market');
        await tester.enterText(fields.at(1), 'Buying groceries');

        await tester.ensureVisible(find.text('Submit Request'));
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Normal outings from 4:30 PM to 6:30 PM use the physical register. Digital gatepass requests are for extended outings only.',
          ),
          findsOneWidget,
        );
        expect(store.sessionRequests, isEmpty);
      },
    );

    testWidgets(
      'creates Pending Approval request on valid extended submission',
      (WidgetTester tester) async {
        final store = GatepassStore();
        final departureDate = DateTime(2026, 12, 12);
        final returnDate = DateTime(2026, 12, 13);

        await tester.pumpWidget(
          buildApp(
            GatepassRequestScreen(
              store: store,
              initialDepartureDate: departureDate,
              initialDepartureTime: const TimeOfDay(hour: 17, minute: 0),
              initialReturnDate: returnDate,
              initialReturnTime: const TimeOfDay(hour: 20, minute: 30),
            ),
          ),
        );

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Hometown');
        await tester.enterText(fields.at(1), 'Weekend family visit');

        await tester.ensureVisible(find.text('Submit Request'));
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(find.text('Gatepass Request Submitted'), findsOneWidget);
        expect(find.text('REQ-1001'), findsOneWidget);
        expect(find.text('Hometown'), findsOneWidget);
        expect(find.text('Pending Approval'), findsOneWidget);
        expect(find.text('12 Dec 2026, 5:00 PM'), findsOneWidget);
        expect(find.text('13 Dec 2026, 8:30 PM'), findsOneWidget);

        expect(store.sessionRequests.length, 1);
        final created = store.sessionRequests.first;
        expect(created.status, GatepassStatus.pending);
        expect(created.passNumber, isNull);
        expect(created.isSampleData, isFalse);
      },
    );

    testWidgets(
      'renders GatepassHistoryScreen with Pending, Approved, Rejected sample data and filters',
      (WidgetTester tester) async {
        final store = GatepassStore();
        store.submitRequest(
          destination: 'Tech Conference',
          reason: 'Inter-college hackathon',
          departureAt: DateTime(2026, 12, 14, 8, 0),
          expectedReturnAt: DateTime(2026, 12, 15, 21, 0),
        );

        await tester.pumpWidget(buildApp(GatepassHistoryScreen(store: store)));

        expect(find.text('My Gatepass History'), findsOneWidget);
        expect(find.text('REQ-1001'), findsOneWidget);
        expect(find.text('Tech Conference'), findsOneWidget);
        expect(find.text('Sample Demo'), findsNWidgets(3));
        expect(find.text('Pending Approval'), findsNWidgets(2));
        expect(find.text('Approved'), findsAtLeastNWidgets(2));
        expect(find.text('Rejected'), findsAtLeastNWidgets(2));

        // Filter by Approved
        await tester.tap(find.widgetWithText(ChoiceChip, 'Approved'));
        await tester.pumpAndSettle();
        expect(find.text('SAMPLE-GP-102'), findsOneWidget);
        expect(find.text('REQ-1001'), findsNothing);

        // Filter by Rejected
        await tester.tap(find.widgetWithText(ChoiceChip, 'Rejected'));
        await tester.pumpAndSettle();
        expect(find.text('SAMPLE-GP-101'), findsOneWidget);
        expect(find.text('SAMPLE-GP-102'), findsNothing);
      },
    );

    testWidgets(
      'StudentDashboard navigates to Request Gatepass and My Gatepass History screens',
      (WidgetTester tester) async {
        final store = GatepassStore();
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));

        // Navigate via Request Gatepass card
        await tester.ensureVisible(find.text('Request Gatepass'));
        await tester.tap(find.text('Request Gatepass'));
        await tester.pumpAndSettle();
        expect(find.byType(GatepassRequestScreen), findsOneWidget);

        // Return to dashboard
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(StudentDashboard), findsOneWidget);

        // Navigate via GatepassStatusCard button
        await tester.ensureVisible(find.text('Request Extended Gatepass'));
        await tester.tap(find.text('Request Extended Gatepass'));
        await tester.pumpAndSettle();
        expect(find.byType(GatepassRequestScreen), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        // Navigate via My Gatepass History card
        await tester.ensureVisible(find.text('My Gatepass History'));
        await tester.tap(find.text('My Gatepass History'));
        await tester.pumpAndSettle();
        expect(find.byType(GatepassHistoryScreen), findsOneWidget);
      },
    );
  });
}
