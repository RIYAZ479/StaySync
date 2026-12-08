import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/student/screens/announcement_detail_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_announcements_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/models/announcement.dart';
import 'package:staysync_mobile/services/announcement_store.dart';

void main() {
  Widget buildApp(Widget child) {
    return MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('Phase 6 Step 3 Student Announcements UI', () {
    testWidgets(
      'displays published announcements, labels sample notices, hides drafts, and updates live',
      (WidgetTester tester) async {
        var tick = DateTime(2026, 12, 8, 9, 0);
        final store = AnnouncementStore(
          includeSampleData: true,
          clock: () => tick,
        );

        // Create a Draft notice that must NEVER appear to students.
        final draft = store.createAnnouncement(
          title: 'Secret Draft Notice',
          message: 'This draft should remain hidden from students.',
          category: AnnouncementCategory.emergency,
          authorId: 'demo-warden-1',
          isImportant: true,
          status: AnnouncementStatus.draft,
        );

        await tester.pumpWidget(
          buildApp(StudentDashboard(announcementStore: store)),
        );

        await tester.scrollUntilVisible(
          find.text('Important Hostel Announcement'),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(find.text('Hostel Announcements'), findsOneWidget);
        expect(find.text('Sample Data'), findsOneWidget);
        expect(find.text('Sample Demo'), findsNWidgets(3));
        expect(find.text('View All'), findsOneWidget);
        expect(find.text('Hostel Maintenance Notice'), findsOneWidget);
        expect(find.text('Mess Timing Update'), findsOneWidget);
        expect(find.text('Important Hostel Announcement'), findsOneWidget);
        expect(find.text('Secret Draft Notice'), findsNothing);

        // Publish the draft and verify UI updates automatically.
        tick = tick.add(const Duration(hours: 2));
        store.publishDraft(draft.id, wardenId: 'demo-warden-1');
        await tester.pumpAndSettle();

        expect(find.text('Secret Draft Notice'), findsOneWidget);

        // Navigate via View All to StudentAnnouncementsScreen.
        await tester.ensureVisible(find.text('View All'));
        await tester.tap(find.text('View All'));
        await tester.pumpAndSettle();

        expect(find.byType(StudentAnnouncementsScreen), findsOneWidget);
        expect(find.text('Secret Draft Notice'), findsOneWidget);
        expect(find.text('Important Hostel Announcement'), findsOneWidget);
      },
    );

    testWidgets(
      'supports category filtering, important-only filtering, and empty state',
      (WidgetTester tester) async {
        var tick = DateTime(2026, 12, 8, 10, 0);
        final store = AnnouncementStore(
          includeSampleData: false,
          clock: () => tick,
        );

        await tester.pumpWidget(
          buildApp(StudentAnnouncementsScreen(store: store)),
        );

        // Empty state when no published announcements exist.
        expect(find.text('No published announcements yet.'), findsOneWidget);

        // Add a draft + 2 published announcements; live update should show only published.
        store.createAnnouncement(
          title: 'Draft Only Notice',
          message: 'Hidden from students.',
          category: AnnouncementCategory.events,
          authorId: 'demo-warden-1',
          status: AnnouncementStatus.draft,
        );

        tick = tick.add(const Duration(minutes: 10));
        store.createAnnouncement(
          title: 'Cultural Night Registration',
          message: 'Register in the recreation room before Friday.',
          category: AnnouncementCategory.events,
          authorId: 'demo-warden-1',
          isImportant: false,
        );

        tick = tick.add(const Duration(minutes: 20));
        store.createAnnouncement(
          title: 'Power Outage Alert',
          message: 'Backup generator maintenance tonight from 11 PM to 12 AM.',
          category: AnnouncementCategory.emergency,
          authorId: 'demo-warden-1',
          isImportant: true,
        );
        await tester.pumpAndSettle();

        expect(find.text('Draft Only Notice'), findsNothing);
        expect(find.text('Cultural Night Registration'), findsOneWidget);
        expect(find.text('Power Outage Alert'), findsOneWidget);

        // Important-only filter keeps only Power Outage Alert.
        await tester.tap(find.text('Important Only'));
        await tester.pumpAndSettle();
        expect(find.text('Power Outage Alert'), findsOneWidget);
        expect(find.text('Cultural Night Registration'), findsNothing);

        // Turn off Important-only and filter by Events category.
        await tester.tap(find.text('Important Only'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceChip, 'Events'));
        await tester.pumpAndSettle();

        expect(find.text('Cultural Night Registration'), findsOneWidget);
        expect(find.text('Power Outage Alert'), findsNothing);

        // Filter by Maintenance -> empty filtered state + Clear Filters.
        await tester.tap(find.widgetWithText(ChoiceChip, 'Maintenance'));
        await tester.pumpAndSettle();
        expect(
          find.text('No announcements match the selected filters.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Clear Filters'));
        await tester.pumpAndSettle();
        expect(find.text('Cultural Night Registration'), findsOneWidget);
        expect(find.text('Power Outage Alert'), findsOneWidget);
      },
    );

    testWidgets(
      'opens AnnouncementDetailScreen with full content, badges, and back navigation',
      (WidgetTester tester) async {
        final store = AnnouncementStore(includeSampleData: true);

        await tester.pumpWidget(
          buildApp(StudentAnnouncementsScreen(store: store)),
        );

        // Tap sample important notice.
        await tester.ensureVisible(find.text('Important Hostel Announcement'));
        await tester.tap(find.text('Important Hostel Announcement'));
        await tester.pumpAndSettle();

        expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
        expect(find.text('Important Hostel Announcement'), findsOneWidget);
        expect(find.text('Hostel Rules'), findsOneWidget);
        expect(find.text('Important'), findsOneWidget);
        expect(find.text('Sample Demo'), findsOneWidget);
        expect(find.text('Sample Demo Notice'), findsOneWidget);
        expect(
          find.textContaining('physical register at the gate'),
          findsOneWidget,
        );

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(StudentAnnouncementsScreen), findsOneWidget);
      },
    );
  });
}
