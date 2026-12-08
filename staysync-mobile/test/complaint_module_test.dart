import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/student/screens/student_complaints_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/features/student/screens/submit_complaint_screen.dart';
import 'package:staysync_mobile/models/complaint.dart';
import 'package:staysync_mobile/services/complaint_store.dart';

void main() {
  Widget buildApp(Widget child) {
    return MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('ComplaintStore visibility & authorization rules', () {
    test(
      'private complaint is visible only to submitter and authorized wardens',
      () {
        final store = ComplaintStore(includeSampleData: false);
        final complaint = store.submitComplaint(
          subject: 'Broken ceiling fan',
          description: 'Fan in Room 204 stopped working.',
          category: ComplaintCategory.electricity,
          visibility: ComplaintVisibility.private,
          submitterId: 'student-A',
          authorizedWardenIds: const ['warden-1'],
        );

        // Submitting student can see it.
        expect(store.complaintsForStudent(studentId: 'student-A'), [complaint]);

        // Other students cannot see private complaint (even with group IDs).
        expect(
          store.complaintsForStudent(
            studentId: 'student-B',
            memberGroupIds: const {'wing-a'},
          ),
          isEmpty,
        );

        // Empty/unknown student ID gets nothing (default deny).
        expect(store.complaintsForStudent(studentId: ''), isEmpty);

        // Explicitly authorized warden can see it; unauthorized warden cannot.
        expect(store.complaintsForWarden(wardenId: 'warden-1'), [complaint]);
        expect(store.complaintsForWarden(wardenId: 'warden-2'), isEmpty);
      },
    );

    test('group complaint is visible only to submitter, permitted group members, and authorized wardens', () {
      final store = ComplaintStore(includeSampleData: false);
      final complaint = store.submitComplaint(
        subject: 'Corridor water cooler leak',
        description: 'Water leaking near Wing B corridor.',
        category: ComplaintCategory.water,
        visibility: ComplaintVisibility.group,
        submitterId: 'student-A',
        groupId: 'wing-b',
        allowedMemberIds: const ['student-B'],
        authorizedWardenIds: const ['warden-2'],
      );

      // Submitter sees it.
      expect(store.complaintsForStudent(studentId: 'student-A'), [complaint]);
      // Explicitly allowed member sees it.
      expect(store.complaintsForStudent(studentId: 'student-B'), [complaint]);
      // Member of matching groupId sees it.
      expect(
        store.complaintsForStudent(
          studentId: 'student-C',
          memberGroupIds: const {'wing-b'},
        ),
        [complaint],
      );
      // Unrelated student outside the group does NOT see it.
      expect(
        store.complaintsForStudent(
          studentId: 'student-D',
          memberGroupIds: const {'wing-a'},
        ),
        isEmpty,
      );

      // Only warden-2 is authorized.
      expect(store.complaintsForWarden(wardenId: 'warden-2'), [complaint]);
      expect(store.complaintsForWarden(wardenId: 'warden-1'), isEmpty);
    });

    test('unauthorized warden cannot update status; valid status progression requires resolution notes on resolve', () {
      final store = ComplaintStore(includeSampleData: false);
      final complaint = store.submitComplaint(
        subject: 'Mess dinner cold',
        description: 'Food served cold after 8:30 PM.',
        category: ComplaintCategory.foodQuality,
        visibility: ComplaintVisibility.group,
        submitterId: 'student-A',
        groupId: 'hostel-mess',
        authorizedWardenIds: const ['warden-1'],
      );

      // Unauthorized warden is blocked.
      expect(
        () => store.updateComplaintStatus(
          complaint.id,
          wardenId: 'warden-99',
          newStatus: ComplaintStatus.inProgress,
        ),
        throwsStateError,
      );

      // Authorized warden moves Submitted -> In Progress.
      final inProgress = store.updateComplaintStatus(
        complaint.id,
        wardenId: 'warden-1',
        newStatus: ComplaintStatus.inProgress,
        resolutionNotes: 'Discussed with mess supervisor.',
      );
      expect(inProgress.status, ComplaintStatus.inProgress);
      expect(inProgress.resolutionNotes, 'Discussed with mess supervisor.');

      // Resolving without notes is rejected.
      expect(
        () => store.updateComplaintStatus(
          complaint.id,
          wardenId: 'warden-1',
          newStatus: ComplaintStatus.resolved,
          resolutionNotes: '   ',
        ),
        throwsArgumentError,
      );

      // Authorized warden resolves with mandatory notes.
      final resolved = store.updateComplaintStatus(
        complaint.id,
        wardenId: 'warden-1',
        newStatus: ComplaintStatus.resolved,
        resolutionNotes: 'Replaced warmer trays in dining hall.',
      );
      expect(resolved.status, ComplaintStatus.resolved);
      expect(resolved.resolvedAt, isNotNull);
      expect(resolved.resolutionNotes, 'Replaced warmer trays in dining hall.');

      // Backwards transition from Resolved is blocked.
      expect(
        () => store.updateComplaintStatus(
          complaint.id,
          wardenId: 'warden-1',
          newStatus: ComplaintStatus.inProgress,
        ),
        throwsStateError,
      );
    });
  });

  group('Phase 5 Step 2 Student Complaints UI', () {
    testWidgets('supports all 7 categories and validates required fields', (
      WidgetTester tester,
    ) async {
      final store = ComplaintStore(includeSampleData: false);

      await tester.pumpWidget(
        buildApp(SubmitComplaintScreen(store: store, studentId: 'student-A')),
      );

      // Empty submit shows validation errors for category, subject, description.
      final submitButton = find.widgetWithText(
        ElevatedButton,
        'Submit Complaint',
      );
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Please select a complaint category'), findsOneWidget);
      expect(find.text('Please enter a complaint subject'), findsOneWidget);
      expect(find.text('Please enter a complaint description'), findsOneWidget);
      expect(store.complaintsForStudent(studentId: 'student-A'), isEmpty);

      // Open category dropdown and verify all 7 categories exist.
      final categoryDropdown = find.byType(
        DropdownButtonFormField<ComplaintCategory>,
      );
      await tester.ensureVisible(categoryDropdown);
      await tester.tap(categoryDropdown);
      await tester.pumpAndSettle();

      for (final category in ComplaintCategory.values) {
        expect(find.text(category.label), findsAtLeastNWidgets(1));
      }

      // Select Cleaning/Sanitation and submit.
      await tester.tap(find.text('Cleaning/Sanitation').last);
      await tester.pumpAndSettle();

      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.at(0), 'Washroom needs cleaning');
      await tester.enterText(
        textFields.at(1),
        'Third-floor washroom drain is blocked.',
      );

      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Complaint Submitted'), findsOneWidget);
      expect(find.text('CMP-1001'), findsOneWidget);
      expect(find.text('Cleaning/Sanitation'), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
    });

    testWidgets(
      'StudentDashboard navigates to StudentComplaintsScreen, isolates private complaints, and refreshes list after submission',
      (WidgetTester tester) async {
        final store = ComplaintStore(includeSampleData: true);

        await tester.pumpWidget(
          buildApp(
            StudentDashboard(complaintStore: store, studentId: 'demo-student'),
          ),
        );

        // Navigate via Submit Complaint service card.
        await tester.ensureVisible(find.text('Submit Complaint'));
        await tester.tap(find.text('Submit Complaint'));
        await tester.pumpAndSettle();

        expect(find.byType(StudentComplaintsScreen), findsOneWidget);

        // Sees own sample private complaint & permitted group complaint (with resolution notes).
        expect(find.text('Study lamp socket sparking'), findsOneWidget);
        expect(
          find.text('Second-floor Wi-Fi drops frequently'),
          findsOneWidget,
        );
        expect(
          find.text('Access point restarted and firmware updated.'),
          findsOneWidget,
        );
        // Does NOT see demo-student-2's private complaint.
        expect(find.text('Private room lock issue'), findsNothing);

        // Open SubmitComplaintScreen from StudentComplaintsScreen.
        await tester.tap(find.text('Submit New Complaint'));
        await tester.pumpAndSettle();
        expect(find.byType(SubmitComplaintScreen), findsOneWidget);

        await tester.tap(
          find.byType(DropdownButtonFormField<ComplaintCategory>),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Room Maintenance').last);
        await tester.pumpAndSettle();

        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), 'Window latch broken');
        await tester.enterText(
          textFields.at(1),
          'Latch on Room 108 window does not close properly.',
        );

        final submitButton = find.widgetWithText(
          ElevatedButton,
          'Submit Complaint',
        );
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        await tester.tap(find.text('View My Complaints'));
        await tester.pumpAndSettle();

        // List refreshed immediately with newly submitted complaint.
        expect(find.byType(StudentComplaintsScreen), findsOneWidget);
        expect(find.text('CMP-1001'), findsOneWidget);
        expect(find.text('Window latch broken'), findsOneWidget);
      },
    );
  });
}
