import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/shared/widgets/approved_gatepass_pass_card.dart';
import 'package:staysync_mobile/features/student/screens/approved_gatepass_screen.dart';
import 'package:staysync_mobile/features/student/screens/gatepass_extension_screen.dart';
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

  group('GatepassStore return-time extension rules', () {
    test('only approved, non-sample gatepasses can be extended', () {
      final store = GatepassStore(includeSampleHistory: true);

      // Sample approved pass cannot be extended.
      expect(
        () => store.submitExtensionRequest(
          requestNumber: 'SAMPLE-GP-102',
          requestedReturnAt: DateTime.now().add(const Duration(days: 1)),
          reason: 'Delay',
        ),
        throwsStateError,
      );

      final pending = store.submitRequest(
        destination: 'Home',
        reason: 'Weekend',
        departureAt: DateTime(2026, 12, 15, 9, 0),
        expectedReturnAt: DateTime(2026, 12, 16, 18, 0),
      );

      // Pending request cannot be extended.
      expect(
        () => store.submitExtensionRequest(
          requestNumber: pending.requestNumber,
          requestedReturnAt: DateTime(2026, 12, 16, 21, 0),
          reason: 'Train delay',
        ),
        throwsStateError,
      );

      // Rejected request cannot be extended.
      final rejectedReq = store.submitRequest(
        destination: 'Mall',
        reason: 'Shopping',
        departureAt: DateTime(2026, 12, 15, 17, 0),
        expectedReturnAt: DateTime(2026, 12, 15, 21, 0),
      );
      store.rejectRequest(rejectedReq.requestNumber, reason: 'Curfew');
      expect(
        () => store.submitExtensionRequest(
          requestNumber: rejectedReq.requestNumber,
          requestedReturnAt: DateTime(2026, 12, 15, 23, 0),
          reason: 'Late bus',
        ),
        throwsStateError,
      );
    });

    test(
      'requested time must be strictly later than current effective deadline',
      () {
        final store = GatepassStore(includeSampleHistory: false);
        final req = store.submitRequest(
          destination: 'Home',
          reason: 'Family event',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: DateTime(2026, 12, 16, 18, 0),
        );
        store.approveRequest(req.requestNumber);

        expect(
          () => store.submitExtensionRequest(
            requestNumber: req.requestNumber,
            requestedReturnAt: DateTime(2026, 12, 16, 18, 0),
            reason: 'Same time',
          ),
          throwsArgumentError,
        );
        expect(
          () => store.submitExtensionRequest(
            requestNumber: req.requestNumber,
            requestedReturnAt: DateTime(2026, 12, 16, 17, 0),
            reason: 'Earlier time',
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'pending extension preserves original deadline and blocks duplicates',
      () {
        final store = GatepassStore(includeSampleHistory: false);
        final originalReturn = DateTime(2026, 12, 16, 18, 0);
        final req = store.submitRequest(
          destination: 'Home',
          reason: 'Family event',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: originalReturn,
        );
        final approved = store.approveRequest(req.requestNumber);

        final ext = store.submitExtensionRequest(
          requestNumber: req.requestNumber,
          requestedReturnAt: DateTime(2026, 12, 16, 21, 0),
          reason: 'Train delayed by 3 hours',
        );

        final updatedPass = store.findRequest(req.requestNumber)!;
        expect(ext.status, GatepassStatus.pending);
        expect(updatedPass.expectedReturnAt, originalReturn);
        expect(updatedPass.extendedReturnAt, isNull);
        expect(updatedPass.effectiveReturnAt, originalReturn);
        expect(updatedPass.passNumber, approved.passNumber);
        expect(store.requests.length, 1); // No duplicate gatepass created.
        expect(store.pendingExtensions.length, 1);
        expect(store.extensionsForGatepass(req.requestNumber).length, 1);

        // Duplicate pending extension is blocked.
        expect(
          () => store.submitExtensionRequest(
            requestNumber: req.requestNumber,
            requestedReturnAt: DateTime(2026, 12, 16, 22, 0),
            reason: 'Another request',
          ),
          throwsStateError,
        );
      },
    );

    test('approval updates effective deadline; rejection requires reason and preserves deadline; reviewed extensions cannot be reviewed again', () {
      final store = GatepassStore(includeSampleHistory: false);
      final originalReturn = DateTime(2026, 12, 16, 18, 0);
      final req = store.submitRequest(
        destination: 'City Hospital',
        reason: 'Medical checkup',
        departureAt: DateTime(2026, 12, 15, 9, 0),
        expectedReturnAt: originalReturn,
      );
      store.approveRequest(req.requestNumber);

      // First extension: rejected with mandatory reason -> preserves deadline.
      final ext1 = store.submitExtensionRequest(
        requestNumber: req.requestNumber,
        requestedReturnAt: DateTime(2026, 12, 16, 22, 0),
        reason: 'Traffic delay',
      );

      expect(
        () => store.rejectExtension(ext1.extensionNumber, reason: '   '),
        throwsArgumentError,
      );

      final rejectedExt = store.rejectExtension(
        ext1.extensionNumber,
        reason: 'Exceeds late-entry window',
      );
      expect(rejectedExt.status, GatepassStatus.rejected);
      expect(rejectedExt.rejectionReason, 'Exceeds late-entry window');
      expect(rejectedExt.reviewedAt, isNotNull);

      final afterReject = store.findRequest(req.requestNumber)!;
      expect(afterReject.expectedReturnAt, originalReturn);
      expect(afterReject.extendedReturnAt, isNull);
      expect(afterReject.effectiveReturnAt, originalReturn);

      // Cannot review an already-rejected extension again.
      expect(
        () => store.approveExtension(ext1.extensionNumber),
        throwsStateError,
      );

      // Second extension: approved -> updates effective deadline, keeps original.
      final newDeadline = DateTime(2026, 12, 16, 20, 30);
      final ext2 = store.submitExtensionRequest(
        requestNumber: req.requestNumber,
        requestedReturnAt: newDeadline,
        reason: 'Doctor advised evening follow-up',
      );
      final approvedExt = store.approveExtension(ext2.extensionNumber);
      expect(approvedExt.status, GatepassStatus.approved);
      expect(approvedExt.reviewedAt, isNotNull);

      final afterApprove = store.findRequest(req.requestNumber)!;
      expect(afterApprove.expectedReturnAt, originalReturn);
      expect(afterApprove.extendedReturnAt, newDeadline);
      expect(afterApprove.effectiveReturnAt, newDeadline);

      // Cannot review an already-approved extension again.
      expect(
        () => store.rejectExtension(ext2.extensionNumber, reason: 'Too late'),
        throwsStateError,
      );
    });
  });

  group('Phase 4 Step 4 Student & Warden Extension UI sync', () {
    testWidgets(
      'StudentDashboard blocks extension without approved pass and validates invalid time',
      (WidgetTester tester) async {
        final store = GatepassStore(includeSampleHistory: false);

        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        await tester.ensureVisible(find.text('Request Time Extension'));
        await tester.tap(find.text('Request Time Extension'));
        await tester.pumpAndSettle();

        expect(find.byType(GatepassExtensionScreen), findsOneWidget);
        expect(find.text('Approved Gatepass Required'), findsOneWidget);

        // Approve a pass and test invalid (earlier) extension time validation.
        final req = store.submitRequest(
          destination: 'Hometown',
          reason: 'Family event',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: DateTime(2026, 12, 16, 18, 0),
        );
        store.approveRequest(req.requestNumber);

        await tester.pumpWidget(
          buildApp(
            GatepassExtensionScreen(
              store: store,
              requestNumber: req.requestNumber,
              initialRequestedDate: DateTime(2026, 12, 16),
              initialRequestedTime: const TimeOfDay(hour: 17, minute: 0),
            ),
          ),
        );
        await tester.enterText(find.byType(TextFormField), 'Bus running late');
        await tester.ensureVisible(find.text('Submit Extension Request'));
        await tester.tap(find.text('Submit Extension Request'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Requested return time must be later than the current effective return deadline.',
          ),
          findsOneWidget,
        );
        expect(store.pendingExtensions, isEmpty);
      },
    );

    testWidgets(
      'End-to-end: Student submits extension, Warden approves, Student views updated pass & history',
      (WidgetTester tester) async {
        final store = GatepassStore(includeSampleHistory: false);
        final req = store.submitRequest(
          destination: 'Hometown',
          reason: 'Family event',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: DateTime(2026, 12, 16, 18, 0),
        );
        final approved = store.approveRequest(req.requestNumber);

        // Student submits extension request.
        await tester.pumpWidget(
          buildApp(
            GatepassExtensionScreen(
              store: store,
              requestNumber: req.requestNumber,
              initialRequestedDate: DateTime(2026, 12, 16),
              initialRequestedTime: const TimeOfDay(hour: 21, minute: 30),
            ),
          ),
        );
        await tester.enterText(
          find.byType(TextFormField),
          'Evening train delayed',
        );
        await tester.ensureVisible(find.text('Submit Extension Request'));
        await tester.tap(find.text('Submit Extension Request'));
        await tester.pumpAndSettle();

        expect(find.text('Extension Request Submitted'), findsOneWidget);
        expect(find.text('EXT-1001'), findsOneWidget);
        expect(find.text('Pending Approval'), findsOneWidget);
        expect(find.text('16 Dec 2026, 6:00 PM'), findsOneWidget);
        expect(find.text('16 Dec 2026, 9:30 PM'), findsOneWidget);

        // Student Dashboard still shows original effective return while pending.
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        expect(
          find.text('Effective return: 16 Dec 2026, 6:00 PM'),
          findsOneWidget,
        );
        expect(
          find.text('Extension EXT-1001 • Pending Approval'),
          findsOneWidget,
        );

        // Warden sees pending extension in WardenDashboard -> Gatepass Approvals.
        await tester.pumpWidget(buildApp(WardenDashboard(store: store)));
        expect(find.text('0 Pending • 1 Ext.'), findsOneWidget);

        await tester.ensureVisible(find.text('Gatepass Approvals'));
        await tester.tap(find.text('Gatepass Approvals'));
        await tester.pumpAndSettle();

        expect(find.byType(WardenGatepassApprovalsScreen), findsOneWidget);
        expect(find.text('Return-Time Extension Requests'), findsOneWidget);
        expect(find.text('EXT-1001'), findsOneWidget);
        expect(find.text('Evening train delayed'), findsOneWidget);

        await tester.ensureVisible(find.text('Approve Extension'));
        await tester.tap(find.text('Approve Extension'));
        await tester.pumpAndSettle();

        expect(store.pendingExtensions, isEmpty);
        expect(
          find.text('Approved EXT-1001 • Return extended'),
          findsOneWidget,
        );

        // Student Dashboard, History, and Approved Pass now reflect both original & effective times.
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        expect(
          find.text('Effective return: 16 Dec 2026, 9:30 PM'),
          findsOneWidget,
        );
        expect(
          find.text('Original return: 16 Dec 2026, 6:00 PM'),
          findsOneWidget,
        );

        await tester.pumpWidget(buildApp(GatepassHistoryScreen(store: store)));
        expect(find.text('Original Return'), findsOneWidget);
        expect(find.text('Effective Return'), findsOneWidget);
        expect(find.text('16 Dec 2026, 6:00 PM'), findsOneWidget);
        expect(find.text('16 Dec 2026, 9:30 PM'), findsAtLeastNWidgets(1));
        expect(find.text('EXT-1001 • Approved'), findsOneWidget);

        final updatedPass = store.findRequest(approved.requestNumber)!;
        await tester.pumpWidget(
          buildApp(ApprovedGatepassScreen(request: updatedPass)),
        );
        expect(find.byType(ApprovedGatepassPassCard), findsOneWidget);
        expect(find.text('EXTENDED'), findsOneWidget);
        expect(find.text('16 Dec 2026, 6:00 PM'), findsOneWidget);
        expect(find.text('16 Dec 2026, 9:30 PM'), findsOneWidget);
        expect(find.textContaining('No QR code required'), findsOneWidget);
      },
    );

    testWidgets(
      'Warden extension rejection requires reason and preserves original return deadline',
      (WidgetTester tester) async {
        final store = GatepassStore(includeSampleHistory: false);
        final req = store.submitRequest(
          destination: 'Home',
          reason: 'Visit',
          departureAt: DateTime(2026, 12, 15, 10, 0),
          expectedReturnAt: DateTime(2026, 12, 16, 18, 0),
        );
        store.approveRequest(req.requestNumber);
        store.submitExtensionRequest(
          requestNumber: req.requestNumber,
          requestedReturnAt: DateTime(2026, 12, 16, 23, 0),
          reason: 'Late bus',
        );

        await tester.pumpWidget(
          buildApp(WardenGatepassApprovalsScreen(store: store)),
        );
        await tester.tap(find.text('Extensions (1)'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Reject Extension'));
        await tester.tap(find.text('Reject Extension'));
        await tester.pumpAndSettle();

        // Empty rejection reason is blocked.
        await tester.tap(find.text('Confirm Reject'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a rejection reason'), findsOneWidget);

        // Provide reason and confirm.
        await tester.enterText(
          find.byType(TextFormField),
          'Return must be before 10 PM',
        );
        await tester.tap(find.text('Confirm Reject'));
        await tester.pumpAndSettle();

        expect(find.text('Rejected EXT-1001'), findsOneWidget);

        // Student Dashboard still shows original deadline + rejection reason.
        await tester.pumpWidget(buildApp(StudentDashboard(store: store)));
        expect(
          find.text('Effective return: 16 Dec 2026, 6:00 PM'),
          findsOneWidget,
        );
        expect(find.text('Extension EXT-1001 • Rejected'), findsOneWidget);
        expect(
          find.text('Reason: Return must be before 10 PM'),
          findsOneWidget,
        );
      },
    );
  });
}
