import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/student/screens/student_complaints_screen.dart';
import 'package:staysync_mobile/features/warden/screens/warden_complaint_detail_screen.dart';
import 'package:staysync_mobile/features/warden/screens/warden_complaints_screen.dart';
import 'package:staysync_mobile/features/warden/screens/warden_dashboard.dart';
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

  group('ComplaintStore Warden authorization & strict transitions', () {
    test(
      'rejects invalid transitions and unauthorized warden modifications',
      () {
        final store = ComplaintStore(includeSampleData: false);
        final complaint = store.submitComplaint(
          subject: 'Broken water pipe',
          description: 'Leak on ground floor.',
          category: ComplaintCategory.water,
          visibility: ComplaintVisibility.private,
          submitterId: 'student-1',
          authorizedWardenIds: const ['warden-1'],
        );

        // Cannot skip Submitted -> Resolved directly.
        expect(
          () => store.updateComplaintStatus(
            complaint.id,
            wardenId: 'warden-1',
            newStatus: ComplaintStatus.resolved,
            resolutionNotes: 'Skipped investigation',
          ),
          throwsStateError,
        );

        // Unauthorized warden cannot view or modify.
        expect(
          store.findVisibleToWarden(complaint.id, wardenId: 'warden-2'),
          isNull,
        );
        expect(
          () => store.updateComplaintStatus(
            complaint.id,
            wardenId: 'warden-2',
            newStatus: ComplaintStatus.inProgress,
          ),
          throwsStateError,
        );

        // Authorized warden moves Submitted -> In Progress.
        store.updateComplaintStatus(
          complaint.id,
          wardenId: 'warden-1',
          newStatus: ComplaintStatus.inProgress,
        );

        // Cannot move backwards In Progress -> Submitted.
        expect(
          () => store.updateComplaintStatus(
            complaint.id,
            wardenId: 'warden-1',
            newStatus: ComplaintStatus.submitted,
          ),
          throwsStateError,
        );

        // Cannot resolve without resolution notes.
        expect(
          () => store.updateComplaintStatus(
            complaint.id,
            wardenId: 'warden-1',
            newStatus: ComplaintStatus.resolved,
            resolutionNotes: '',
          ),
          throwsArgumentError,
        );

        // Valid transition In Progress -> Resolved saves notes.
        final resolved = store.updateComplaintStatus(
          complaint.id,
          wardenId: 'warden-1',
          newStatus: ComplaintStatus.resolved,
          resolutionNotes: 'Pipe joint replaced.',
        );
        expect(resolved.status, ComplaintStatus.resolved);
        expect(resolved.resolutionNotes, 'Pipe joint replaced.');
      },
    );
  });

  group('Phase 5 Step 3 Warden Complaints UI & Sync', () {
    testWidgets(
      'WardenDashboard opens WardenComplaintsScreen showing only authorized complaints',
      (WidgetTester tester) async {
        final complaintStore = ComplaintStore(includeSampleData: true);

        await tester.pumpWidget(
          buildApp(
            WardenDashboard(
              complaintStore: complaintStore,
              wardenId: 'demo-warden-1',
            ),
          ),
        );

        await tester.ensureVisible(find.text('Complaints'));
        await tester.tap(find.text('Complaints'));
        await tester.pumpAndSettle();

        expect(find.byType(WardenComplaintsScreen), findsOneWidget);
        // Authorized for demo-warden-1:
        expect(find.text('Study lamp socket sparking'), findsOneWidget);
        expect(
          find.text('Second-floor Wi-Fi drops frequently'),
          findsOneWidget,
        );
        // Authorized only for demo-warden-2 (must NOT be visible):
        expect(find.text('Private room lock issue'), findsNothing);
      },
    );

    testWidgets(
      'unauthorized warden sees empty list and locked detail screen',
      (WidgetTester tester) async {
        final complaintStore = ComplaintStore(includeSampleData: true);

        await tester.pumpWidget(
          buildApp(
            WardenComplaintsScreen(
              store: complaintStore,
              wardenId: 'warden-unauthorized',
            ),
          ),
        );

        expect(find.text('No authorized complaints found.'), findsOneWidget);
        expect(find.text('Study lamp socket sparking'), findsNothing);
        expect(find.text('Private room lock issue'), findsNothing);

        // Direct navigation to detail screen for unauthorized complaint is blocked.
        await tester.pumpWidget(
          buildApp(
            WardenComplaintDetailScreen(
              complaintId: 'SAMPLE-CMP-103',
              store: complaintStore,
              wardenId: 'warden-unauthorized',
            ),
          ),
        );

        expect(find.text('Unauthorized or Unavailable'), findsOneWidget);
        expect(find.text('Study lamp socket sparking'), findsNothing);
        expect(find.text('Mark In Progress'), findsNothing);
        expect(find.text('Resolve Complaint'), findsNothing);
      },
    );

    testWidgets('status and category filters work and show clear empty state', (
      WidgetTester tester,
    ) async {
      final complaintStore = ComplaintStore(includeSampleData: true);

      await tester.pumpWidget(
        buildApp(
          WardenComplaintsScreen(
            store: complaintStore,
            wardenId: 'demo-warden-1',
          ),
        ),
      );

      // Status filter: Resolved -> only Wi-Fi complaint shown.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Resolved'));
      await tester.pumpAndSettle();
      expect(find.text('Second-floor Wi-Fi drops frequently'), findsOneWidget);
      expect(find.text('Study lamp socket sparking'), findsNothing);

      // Category filter: Electricity + Resolved -> empty state + Clear Filters.
      await tester.tap(
        find.byType(DropdownButtonFormField<ComplaintCategory?>),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Electricity').last);
      await tester.pumpAndSettle();

      expect(
        find.text('No complaints match the selected filters.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Clear Filters'));
      await tester.pumpAndSettle();

      expect(find.text('Study lamp socket sparking'), findsOneWidget);
      expect(find.text('Second-floor Wi-Fi drops frequently'), findsOneWidget);
    });

    testWidgets(
      'warden transitions Submitted -> In Progress -> Resolved with mandatory notes and syncs with student view',
      (WidgetTester tester) async {
        final store = ComplaintStore(includeSampleData: false);
        final submitted = store.submitComplaint(
          subject: 'Corridor light flickering',
          description: 'Tube light outside Room 212 keeps flickering.',
          category: ComplaintCategory.electricity,
          visibility: ComplaintVisibility.private,
          submitterId: 'student-1',
          authorizedWardenIds: const ['demo-warden-1'],
        );

        await tester.pumpWidget(
          buildApp(
            WardenComplaintsScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );

        await tester.tap(find.text('Corridor light flickering'));
        await tester.pumpAndSettle();

        expect(find.byType(WardenComplaintDetailScreen), findsOneWidget);
        expect(
          find.text('Tube light outside Room 212 keeps flickering.'),
          findsOneWidget,
        );

        // Submitted -> In Progress with optional note.
        await tester.enterText(
          find.byType(TextFormField),
          'Checked wiring panel.',
        );
        await tester.ensureVisible(find.text('Mark In Progress'));
        await tester.tap(find.text('Mark In Progress'));
        await tester.pumpAndSettle();

        expect(
          find.text('${submitted.id} marked as In Progress'),
          findsOneWidget,
        );
        expect(find.text('Resolve Complaint'), findsOneWidget);

        // Attempting to resolve with empty notes is blocked by validation.
        await tester.enterText(find.byType(TextFormField), '   ');
        await tester.ensureVisible(find.text('Resolve Complaint'));
        await tester.tap(find.text('Resolve Complaint'));
        await tester.pumpAndSettle();
        expect(
          find.text('Please enter resolution notes before resolving'),
          findsOneWidget,
        );

        // Enter final resolution notes and resolve.
        await tester.enterText(
          find.byType(TextFormField),
          'Replaced starter and tube light.',
        );
        await tester.ensureVisible(find.text('Resolve Complaint'));
        await tester.tap(find.text('Resolve Complaint'));
        await tester.pumpAndSettle();

        expect(find.text('${submitted.id} marked as Resolved'), findsOneWidget);
        expect(find.text('Resolved'), findsOneWidget);
        expect(find.text('Replaced starter and tube light.'), findsOneWidget);

        // Verify student screen reflects updated status and resolution notes without duplicating.
        await tester.pumpWidget(
          buildApp(
            StudentComplaintsScreen(store: store, studentId: 'student-1'),
          ),
        );

        expect(find.text(submitted.id), findsOneWidget);
        expect(find.text('Corridor light flickering'), findsOneWidget);
        expect(find.text('Resolved'), findsAtLeastNWidgets(2));
        expect(find.text('Replaced starter and tube light.'), findsOneWidget);
        expect(store.complaintsForStudent(studentId: 'student-1').length, 1);
      },
    );
  });
}
