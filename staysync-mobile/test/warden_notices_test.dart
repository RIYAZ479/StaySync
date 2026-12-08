import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/core/theme/app_theme.dart';
import 'package:staysync_mobile/features/student/screens/announcement_detail_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_announcements_screen.dart';
import 'package:staysync_mobile/features/student/screens/student_dashboard.dart';
import 'package:staysync_mobile/features/warden/screens/post_notice_screen.dart';
import 'package:staysync_mobile/features/warden/screens/warden_dashboard.dart';
import 'package:staysync_mobile/features/warden/screens/warden_notices_screen.dart';
import 'package:staysync_mobile/models/announcement.dart';
import 'package:staysync_mobile/services/announcement_store.dart';
import 'package:staysync_mobile/services/complaint_store.dart';
import 'package:staysync_mobile/services/gatepass_store.dart';

void main() {
  Widget buildApp(Widget child) {
    return MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('Phase 6 Step 4 Warden Notices and Post Notice UI', () {
    testWidgets(
      'displays authorized warden notices, supports status filters, and hides other wardens drafts',
      (WidgetTester tester) async {
        final store = AnnouncementStore(
          includeSampleData: true,
          authorizedPublisherIds: const {'demo-warden-1', 'demo-warden-2'},
        );

        store.createAnnouncement(
          title: 'Own Warden Draft',
          message: 'Draft created by demo-warden-1.',
          category: AnnouncementCategory.maintenance,
          authorId: 'demo-warden-1',
          status: AnnouncementStatus.draft,
        );
        store.createAnnouncement(
          title: 'Other Warden Secret Draft',
          message: 'Draft owned by demo-warden-2.',
          category: AnnouncementCategory.events,
          authorId: 'demo-warden-2',
          status: AnnouncementStatus.draft,
        );

        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hostel Notices'), findsOneWidget);
        expect(find.text('Own Warden Draft'), findsOneWidget);
        expect(find.text('Hostel Maintenance Notice'), findsOneWidget);
        expect(find.text('Sample Demo'), findsWidgets);
        // Draft owned by another publisher must remain hidden in UI.
        expect(find.text('Other Warden Secret Draft'), findsNothing);

        // Filter: Draft
        await tester.tap(find.widgetWithText(ChoiceChip, 'Draft'));
        await tester.pumpAndSettle();
        expect(find.text('Own Warden Draft'), findsOneWidget);
        expect(find.text('Hostel Maintenance Notice'), findsNothing);

        // Filter: Published
        await tester.tap(find.widgetWithText(ChoiceChip, 'Published'));
        await tester.pumpAndSettle();
        expect(find.text('Own Warden Draft'), findsNothing);
        expect(find.text('Hostel Maintenance Notice'), findsOneWidget);

        // Tap into detail screen from a card.
        await tester.tap(find.text('Hostel Maintenance Notice'));
        await tester.pumpAndSettle();
        expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
      },
    );

    testWidgets(
      'validates empty fields, creates a draft, keeps it hidden from students, and publishes it live',
      (WidgetTester tester) async {
        final store = AnnouncementStore(includeSampleData: false);

        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No announcements yet.'), findsOneWidget);

        // Open PostNoticeScreen.
        await tester.tap(find.widgetWithText(ElevatedButton, 'Create Notice'));
        await tester.pumpAndSettle();
        expect(find.byType(PostNoticeScreen), findsOneWidget);

        // Submit blank form -> triggers validation errors and adds nothing.
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Publish Notice'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Publish Notice'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a notice title.'), findsOneWidget);
        expect(find.text('Please enter the notice message.'), findsOneWidget);
        expect(store.noticesForWarden(wardenId: 'demo-warden-1'), isEmpty);

        // Fill form and save as Draft.
        await tester.enterText(
          find.byKey(const Key('notice_title_field')),
          'Lift Servicing Schedule',
        );
        await tester.tap(find.byKey(const Key('notice_category_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Maintenance').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('notice_message_field')),
          'Block B elevator will be serviced tomorrow from 10 AM to 12 PM.',
        );
        await tester.ensureVisible(
          find.byKey(const Key('notice_important_switch')),
        );
        await tester.tap(find.byKey(const Key('notice_important_switch')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.widgetWithText(OutlinedButton, 'Save Draft'),
        );
        await tester.tap(find.widgetWithText(OutlinedButton, 'Save Draft'));
        await tester.pumpAndSettle();

        expect(find.byType(WardenNoticesScreen), findsOneWidget);
        expect(find.text('Lift Servicing Schedule'), findsOneWidget);
        expect(find.text('Important'), findsOneWidget);
        expect(store.publishedAnnouncements, isEmpty);

        // Verify Student views still hide drafts.
        await tester.pumpWidget(
          buildApp(StudentAnnouncementsScreen(store: store)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lift Servicing Schedule'), findsNothing);

        await tester.pumpWidget(
          buildApp(
            StudentDashboard(
              store: GatepassStore(),
              complaintStore: ComplaintStore(),
              announcementStore: store,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lift Servicing Schedule'), findsNothing);

        // Return to WardenNoticesScreen and publish the draft from the card action.
        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(ElevatedButton, 'Publish'));
        await tester.pumpAndSettle();

        expect(store.publishedAnnouncements.length, 1);
        expect(
          store.publishedAnnouncements.first.title,
          'Lift Servicing Schedule',
        );
        expect(find.widgetWithText(ElevatedButton, 'Publish'), findsNothing);

        // StudentAnnouncementsScreen now displays the published notice.
        await tester.pumpWidget(
          buildApp(StudentAnnouncementsScreen(store: store)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Lift Servicing Schedule'), findsOneWidget);
      },
    );

    testWidgets(
      'edits Draft and Published notices without converting Published back into Draft',
      (WidgetTester tester) async {
        final store = AnnouncementStore(includeSampleData: false);
        final draft = store.createAnnouncement(
          title: 'Initial Draft Title',
          message: 'Initial draft message body.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
          status: AnnouncementStatus.draft,
        );

        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );
        await tester.pumpAndSettle();

        // Edit Draft and publish it from PostNoticeScreen.
        await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Notice'), findsOneWidget);
        expect(find.text('Initial Draft Title'), findsOneWidget);
        expect(
          find.widgetWithText(OutlinedButton, 'Save Draft'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('notice_title_field')),
          'Published Curfew Update',
        );
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Publish Notice'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Publish Notice'));
        await tester.pumpAndSettle();

        final published = store.publishedAnnouncements.first;
        expect(published.id, draft.id);
        expect(published.title, 'Published Curfew Update');
        expect(published.status, AnnouncementStatus.published);

        // Allow floating SnackBar to dismiss before opening the edit screen again.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Edit the now-Published notice -> must NOT offer Save Draft, keeps Published status.
        await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(OutlinedButton, 'Save Draft'), findsNothing);
        expect(
          find.widgetWithText(ElevatedButton, 'Save Changes'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('notice_message_field')),
          'Updated gate curfew timing is 10:30 PM on weekdays.',
        );
        await tester.ensureVisible(
          find.widgetWithText(ElevatedButton, 'Save Changes'),
        );
        await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
        await tester.pumpAndSettle();

        expect(store.publishedAnnouncements.length, 1);
        expect(
          store.publishedAnnouncements.first.message,
          'Updated gate curfew timing is 10:30 PM on weekdays.',
        );
        expect(
          store.publishedAnnouncements.first.status,
          AnnouncementStatus.published,
        );
      },
    );

    testWidgets(
      'confirms before deleting a notice and updates live when store changes externally',
      (WidgetTester tester) async {
        final store = AnnouncementStore(includeSampleData: false);
        final notice = store.createAnnouncement(
          title: 'Temporary Notice',
          message: 'This notice will be cancelled first, then deleted.',
          category: AnnouncementCategory.other,
          authorId: 'demo-warden-1',
          status: AnnouncementStatus.published,
        );

        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );
        await tester.pumpAndSettle();

        // Cancel delete dialog preserves notice.
        await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Notice'), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Temporary Notice'), findsOneWidget);
        expect(store.publishedAnnouncements.length, 1);

        // Confirm delete removes notice.
        await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Delete'));
        await tester.pumpAndSettle();

        expect(find.text('Temporary Notice'), findsNothing);
        expect(store.publishedAnnouncements, isEmpty);
        expect(notice.id, isNotEmpty);

        // Live updates via external AnnouncementStore mutation.
        store.createAnnouncement(
          title: 'External Live Notice',
          message: 'Added directly to the store.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
          status: AnnouncementStatus.published,
        );
        await tester.pumpAndSettle();
        expect(find.text('External Live Notice'), findsOneWidget);
      },
    );

    testWidgets(
      'blocks unauthorized wardens in WardenNoticesScreen and PostNoticeScreen without modifying store',
      (WidgetTester tester) async {
        final store = AnnouncementStore(includeSampleData: false);
        store.createAnnouncement(
          title: 'Authorized Notice',
          message: 'Created by authorized warden.',
          category: AnnouncementCategory.hostelRules,
          authorId: 'demo-warden-1',
          status: AnnouncementStatus.published,
        );

        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'unauthorized-warden'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Publishing Permission Required'), findsOneWidget);
        expect(find.text('Authorized Notice'), findsNothing);
        expect(
          find.widgetWithText(ElevatedButton, 'Create Notice'),
          findsNothing,
        );

        // Opening PostNoticeScreen directly as an unauthorized warden blocks controls.
        await tester.pumpWidget(
          buildApp(
            PostNoticeScreen(store: store, wardenId: 'unauthorized-warden'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Publishing Permission Required'), findsOneWidget);
        final publishButton = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Publish Notice'),
        );
        expect(publishButton.onPressed, isNull);
        expect(store.publishedAnnouncements.length, 1);
      },
    );

    testWidgets(
      'navigates from WardenDashboard Post Notice tool card to WardenNoticesScreen',
      (WidgetTester tester) async {
        final gatepassStore = GatepassStore();
        final complaintStore = ComplaintStore(includeSampleData: true);
        final announcementStore = AnnouncementStore(includeSampleData: true);

        await tester.pumpWidget(
          buildApp(
            WardenDashboard(
              store: gatepassStore,
              complaintStore: complaintStore,
              announcementStore: announcementStore,
              wardenId: 'demo-warden-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Post Notice'));
        await tester.tap(find.text('Post Notice'));
        await tester.pumpAndSettle();

        expect(find.byType(WardenNoticesScreen), findsOneWidget);
        expect(find.text('Hostel Notices'), findsOneWidget);
        expect(find.text('Hostel Maintenance Notice'), findsOneWidget);
      },
    );

    testWidgets(
      'shows sample notices and other wardens published notices as read-only without edit/delete actions',
      (WidgetTester tester) async {
        final store = AnnouncementStore(
          includeSampleData: true,
          authorizedPublisherIds: const {'demo-warden-1', 'demo-warden-2'},
        );

        final ownNotice = store.createAnnouncement(
          title: 'Own Published Notice',
          message: 'Editable only by demo-warden-1.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
          wardenId: 'demo-warden-1',
          status: AnnouncementStatus.published,
        );
        final otherPublished = store.createAnnouncement(
          title: 'Other Warden Published Notice',
          message: 'Read-only to demo-warden-1.',
          category: AnnouncementCategory.events,
          authorId: 'demo-warden-2',
          wardenId: 'demo-warden-2',
          status: AnnouncementStatus.published,
        );
        store.createAnnouncement(
          title: 'Other Warden Private Draft',
          message: 'Hidden from demo-warden-1.',
          category: AnnouncementCategory.other,
          authorId: 'demo-warden-2',
          wardenId: 'demo-warden-2',
          status: AnnouncementStatus.draft,
        );

        await tester.pumpWidget(
          buildApp(
            WardenNoticesScreen(store: store, wardenId: 'demo-warden-1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Own Published Notice'), findsOneWidget);
        expect(find.text('Other Warden Published Notice'), findsOneWidget);
        expect(find.text('Hostel Maintenance Notice'), findsOneWidget);
        expect(find.text('Other Warden Private Draft'), findsNothing);

        // Only ownNotice gets Edit/Delete buttons; sample and otherPublished are read-only.
        expect(find.widgetWithText(OutlinedButton, 'Edit'), findsOneWidget);
        expect(find.widgetWithText(OutlinedButton, 'Delete'), findsOneWidget);
        expect(find.text('Sample notice (read-only)'), findsNWidgets(3));
        expect(
          find.text('Published by ${otherPublished.authorLabel} (read-only)'),
          findsOneWidget,
        );
        expect(ownNotice.id, isNotEmpty);

        // Opening PostNoticeScreen directly on another warden's notice shows Read-Only Notice.
        await tester.pumpWidget(
          buildApp(
            PostNoticeScreen(
              store: store,
              wardenId: 'demo-warden-1',
              announcement: otherPublished,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Read-Only Notice'), findsOneWidget);
        final saveChangesButton = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Save Changes'),
        );
        expect(saveChangesButton.onPressed, isNull);
      },
    );
  });
}
