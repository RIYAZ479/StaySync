import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/shared/widgets/approved_gatepass_pass_card.dart';
import 'package:staysync_mobile/features/student/screens/approved_gatepass_screen.dart';
import 'package:staysync_mobile/features/student/screens/gatepass_history_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/features/warden/screens/warden_dashboard.dart';
import 'package:staysync_mobile/features/warden/screens/warden_gatepass_approvals_screen.dart';
import 'package:staysync_mobile/models/gatepass_request.dart';
import 'package:staysync_mobile/services/gatepass_store.dart';

void main() {
  Widget buildApp(Widget child) {
    return MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('GatepassStore manual approval & rejection', () {
    test('approveRequest generates unique GP-YYYY-XXXX pass numbers', () {
      final store = GatepassStore(includeSampleHistory: false);
      final req1 = store.submitRequest(
        destination: 'Home',
        reason: 'Weekend',
        departureAt: DateTime(2026, 12, 12, 17, 0),
        expectedReturnAt: DateTime(2026, 12, 13, 19, 0),
      );
      final req2 = store.submitRequest(
        destination: 'Hospital',
        reason: 'Checkup',
        departureAt: DateTime(2026, 12, 14, 9, 0),
        expectedReturnAt: DateTime(2026, 12, 14, 20, 0),
      );

      final approved1 = store.approveRequest(req1.requestNumber);
      final approved2 = store.approveRequest(req2.requestNumber);
      final year = DateTime.now().year;

      expect(approved1.status, GatepassStatus.approved);
      expect(approved1.passNumber, 'GP-$year-1001');
      expect(approved1.reviewedAt, isNotNull);

      expect(approved2.status, GatepassStatus.approved);
      expect(approved2.passNumber, 'GP-$year-1002');
      expect(approved2.passNumber, isNot(approved1.passNumber));
    });

    test(
      'rejectRequest requires a non-empty reason and keeps passNumber null',
      () {
        final store = GatepassStore(includeSampleHistory: false);
        final req = store.submitRequest(
          destination: 'Mall',
          reason: 'Shopping',
          departureAt: DateTime(2026, 12, 12, 17, 0),
          expectedReturnAt: DateTime(2026, 12, 12, 21, 0),
        );

        expect(
          () => store.rejectRequest(req.requestNumber, reason: '   '),
          throwsArgumentError,
        );

        final rejected = store.rejectRequest(
          req.requestNumber,
          reason: 'Exam week curfew',
        );
        expect(rejected.status, GatepassStatus.rejected);
        expect(rejected.passNumber, isNull);
        expect(rejected.remarks, 'Exam week curfew');
        expect(rejected.reviewedAt, isNotNull);
      },
    );

    test('activeApprovedSessionPass ignores sample demo approved entries', () {
      final store = GatepassStore(includeSampleHistory: true);

      // Sample approved entry SAMPLE-GP-102 must NOT become active pass.
      expect(store.activeApprovedSessionPass, isNull);
      expect(store.latestSessionRequest, isNull);
    });
  });

  group('Phase 4 Step 3 Warden Approval & Pass Image UI', () {
    testWidgets(
      'warden manually approves student request and updates student dashboard',
      (WidgetTester tester) async {
        final store = GatepassStore();
        final submitted = store.submitRequest(
          destination: 'Hometown',
          reason: 'Family function',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: DateTime(2026, 12, 16, 20, 0),
        );

        // Student initially sees No Active Gatepass (ignoring sample approved item).
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        expect(find.text('No Active Gatepass'), findsOneWidget);
        expect(
          find.text(
            'Latest Request: ${submitted.requestNumber} • Pending Approval',
          ),
          findsOneWidget,
        );

        // Warden opens dashboard -> Gatepass Approvals and approves the request.
        await tester.pumpWidget(buildApp(WardenDashboard(store: store)));
        await tester.ensureVisible(find.text('Gatepass Approvals'));
        await tester.tap(find.text('Gatepass Approvals'));
        await tester.pumpAndSettle();

        expect(find.byType(WardenGatepassApprovalsScreen), findsOneWidget);
        expect(find.text(submitted.requestNumber), findsOneWidget);

        await tester.tap(find.text('Approve').first);
        await tester.pumpAndSettle();

        final year = DateTime.now().year;
        final expectedPass = 'GP-$year-1001';
        expect(
          find.text('Approved ${submitted.requestNumber} • Pass $expectedPass'),
          findsOneWidget,
        );

        // Switch to Approved filter and verify View Pass Image appears.
        await tester.tap(find.widgetWithText(ChoiceChip, 'Approved'));
        await tester.pumpAndSettle();
        expect(find.text(expectedPass), findsOneWidget);
        expect(find.text('View Pass Image'), findsAtLeastNWidgets(1));

        // Student Dashboard now shows Active Gatepass with the unique pass number.
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        expect(find.text('Active Gatepass'), findsOneWidget);
        expect(find.textContaining(expectedPass), findsOneWidget);
        expect(find.text('View Approved Pass'), findsOneWidget);

        // Tap View Approved Pass -> opens ApprovedGatepassScreen.
        await tester.ensureVisible(find.text('View Approved Pass'));
        await tester.tap(find.text('View Approved Pass'));
        await tester.pumpAndSettle();
        expect(find.byType(ApprovedGatepassScreen), findsOneWidget);
        expect(find.byType(ApprovedGatepassPassCard), findsOneWidget);
        expect(find.text(expectedPass), findsOneWidget);
      },
    );

    testWidgets(
      'warden rejection requires a reason and updates student views',
      (WidgetTester tester) async {
        final store = GatepassStore(includeSampleHistory: false);
        final submitted = store.submitRequest(
          destination: 'City Center',
          reason: 'Dinner with friends',
          departureAt: DateTime(2026, 12, 15, 19, 0),
          expectedReturnAt: DateTime(2026, 12, 15, 22, 30),
        );

        await tester.pumpWidget(
          buildApp(WardenGatepassApprovalsScreen(store: store)),
        );

        await tester.tap(find.text('Reject'));
        await tester.pumpAndSettle();

        // Submitting empty rejection reason is blocked.
        await tester.tap(find.text('Confirm Reject'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a rejection reason'), findsOneWidget);

        // Enter valid rejection reason and confirm.
        await tester.enterText(
          find.byType(TextFormField),
          'Curfew starts at 9:30 PM',
        );
        await tester.tap(find.text('Confirm Reject'));
        await tester.pumpAndSettle();

        expect(
          find.text('Rejected ${submitted.requestNumber}'),
          findsOneWidget,
        );

        // Student Dashboard shows Rejected status + reason, no active pass.
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        expect(find.text('No Active Gatepass'), findsOneWidget);
        expect(
          find.text('Latest Request: ${submitted.requestNumber} • Rejected'),
          findsOneWidget,
        );
        expect(find.text('Reason: Curfew starts at 9:30 PM'), findsOneWidget);

        // Gatepass History shows Rejected status + rejection reason, no pass image button.
        await tester.pumpWidget(buildApp(GatepassHistoryScreen(store: store)));
        expect(find.text('Rejection Reason'), findsOneWidget);
        expect(find.text('Curfew starts at 9:30 PM'), findsOneWidget);
        expect(find.text('View Pass Image'), findsNothing);
      },
    );

    testWidgets(
      'ApprovedGatepassScreen blocks pass image for pending/rejected and generates PNG for approved',
      (WidgetTester tester) async {
        final pending = GatepassRequest(
          requestNumber: 'REQ-1001',
          destination: 'Home',
          reason: 'Visit',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: DateTime(2026, 12, 16, 18, 0),
          status: GatepassStatus.pending,
          createdAt: DateTime(2026, 12, 14, 9, 0),
        );

        await tester.pumpWidget(
          buildApp(ApprovedGatepassScreen(request: pending)),
        );
        expect(find.text('Pass Image Unavailable'), findsOneWidget);
        expect(find.byType(ApprovedGatepassPassCard), findsNothing);
        expect(find.text('Generate Pass Image'), findsNothing);

        final approved = pending.copyWith(
          status: GatepassStatus.approved,
          passNumber: 'GP-2026-1001',
          reviewedAt: DateTime(2026, 12, 14, 11, 0),
        );

        await tester.pumpWidget(
          buildApp(ApprovedGatepassScreen(request: approved)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ApprovedGatepassPassCard), findsOneWidget);
        expect(find.text('GP-2026-1001'), findsOneWidget);
        expect(find.textContaining('No QR code required'), findsOneWidget);

        await tester.ensureVisible(find.text('Generate Pass Image'));
        await tester.tap(find.text('Generate Pass Image'));
        await tester.runAsync(() async {
          for (int attempt = 0; attempt < 40; attempt++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            if (!tester.binding.inTest) {
              break;
            }
            if (find
                .textContaining('Generated Pass Image (')
                .evaluate()
                .isNotEmpty) {
              break;
            }
            await tester.pump();
          }
        });
        await tester.pumpAndSettle();

        expect(find.textContaining('Generated Pass Image ('), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
      },
    );
  });
}
