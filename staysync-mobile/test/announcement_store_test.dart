import 'package:flutter_test/flutter_test.dart';
import 'package:staysync_mobile/models/announcement.dart';
import 'package:staysync_mobile/services/announcement_store.dart';

void main() {
  group('AnnouncementStore data layer', () {
    test('seeds the 3 sample demo notices clearly marked isSampleData', () {
      final store = AnnouncementStore(includeSampleData: true);

      final published = store.publishedAnnouncements;
      expect(published.length, 3);
      expect(published.every((a) => a.isSampleData), isTrue);
      expect(published.map((a) => a.title).toList(), [
        'Hostel Maintenance Notice',
        'Mess Timing Update',
        'Important Hostel Announcement',
      ]);
      expect(
        published.every((a) => a.authorLabel == 'Sample Demo Notice'),
        isTrue,
      );
    });

    test('creates draft and published announcements with unique IDs and hides drafts from students', () {
      var tick = DateTime(2026, 12, 8, 9, 0);
      final store = AnnouncementStore(
        includeSampleData: false,
        clock: () => tick,
      );

      final draft = store.createAnnouncement(
        title: 'Water Pump Check',
        message: 'Checking overhead tank pressure at noon.',
        category: AnnouncementCategory.maintenance,
        authorId: 'demo-warden-1',
        status: AnnouncementStatus.draft,
      );

      tick = tick.add(const Duration(minutes: 5));
      final published = store.createAnnouncement(
        title: 'Annual Hostel Meeting',
        message: 'Attendance is mandatory in the common hall at 7 PM.',
        category: AnnouncementCategory.events,
        authorId: 'demo-warden-1',
        isImportant: true,
        status: AnnouncementStatus.published,
      );

      expect(draft.id, 'ANN-1001');
      expect(draft.status, AnnouncementStatus.draft);
      expect(draft.publishedAt, isNull);
      expect(draft.isSampleData, isFalse);

      expect(published.id, 'ANN-1002');
      expect(published.id, isNot(draft.id));
      expect(published.status, AnnouncementStatus.published);
      expect(published.publishedAt, tick);
      expect(published.isImportant, isTrue);

      // Students see only Published notices, never Drafts.
      expect(store.publishedAnnouncements, [published]);

      // Authorized warden sees both Draft and Published notices.
      expect(store.noticesForWarden(wardenId: 'demo-warden-1').length, 2);
    });

    test('publishes an existing draft and notifies listeners', () {
      var tick = DateTime(2026, 12, 8, 10, 0);
      final store = AnnouncementStore(
        includeSampleData: false,
        clock: () => tick,
      );
      int notifications = 0;
      store.addListener(() => notifications++);

      final draft = store.createAnnouncement(
        title: 'Fire Drill Tomorrow',
        message: 'Hostel evacuation drill at 9:00 AM.',
        category: AnnouncementCategory.emergency,
        authorId: 'demo-warden-1',
        isImportant: true,
        status: AnnouncementStatus.draft,
      );
      expect(store.publishedAnnouncements, isEmpty);

      tick = tick.add(const Duration(minutes: 15));
      final published = store.publishDraft(draft.id, wardenId: 'demo-warden-1');

      expect(published.status, AnnouncementStatus.published);
      expect(published.publishedAt, tick);
      expect(published.updatedAt, tick);
      expect(store.publishedAnnouncements, [published]);
      expect(notifications, 2);

      // Re-publishing an already published announcement is rejected.
      expect(
        () => store.publishDraft(draft.id, wardenId: 'demo-warden-1'),
        throwsStateError,
      );
    });

    test('enforces default-deny authorization for create, publish, edit, delete, and listing', () {
      final store = AnnouncementStore(
        includeSampleData: false,
        authorizedPublisherIds: const {'demo-warden-1'},
      );

      expect(store.canWardenPublish('demo-warden-1'), isTrue);
      expect(store.canWardenPublish('demo-warden-2'), isFalse);
      expect(store.canWardenPublish(''), isFalse);

      // Unauthorized warden cannot create.
      expect(
        () => store.createAnnouncement(
          title: 'Unauthorized Notice',
          message: 'Should fail.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-2',
        ),
        throwsStateError,
      );

      final draft = store.createAnnouncement(
        title: 'Authorized Draft',
        message: 'Only demo-warden-1 can manage this.',
        category: AnnouncementCategory.hostelRules,
        authorId: 'demo-warden-1',
        status: AnnouncementStatus.draft,
      );

      // Unauthorized warden gets empty list and cannot publish, edit, or delete.
      expect(store.noticesForWarden(wardenId: 'demo-warden-2'), isEmpty);
      expect(
        () => store.publishDraft(draft.id, wardenId: 'demo-warden-2'),
        throwsStateError,
      );
      expect(
        () => store.updateAnnouncement(
          draft.id,
          wardenId: 'demo-warden-2',
          title: 'Tampered',
        ),
        throwsStateError,
      );
      expect(
        () => store.deleteAnnouncement(draft.id, wardenId: 'demo-warden-2'),
        throwsStateError,
      );
    });

    test(
      'supports authorized editing, deletion, and newest-first ordering',
      () {
        var tick = DateTime(2026, 12, 8, 8, 0);
        final store = AnnouncementStore(
          includeSampleData: false,
          clock: () => tick,
        );

        final older = store.createAnnouncement(
          title: 'First Notice',
          message: 'Older announcement.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
        );

        tick = tick.add(const Duration(hours: 1));
        final newer = store.createAnnouncement(
          title: 'Second Notice',
          message: 'Newer announcement.',
          category: AnnouncementCategory.other,
          authorId: 'demo-warden-1',
        );

        expect(store.publishedAnnouncements.map((a) => a.id).toList(), [
          newer.id,
          older.id,
        ]);

        tick = tick.add(const Duration(minutes: 30));
        final edited = store.updateAnnouncement(
          older.id,
          wardenId: 'demo-warden-1',
          title: 'First Notice (Updated)',
          message: 'Updated details.',
          category: AnnouncementCategory.hostelRules,
          isImportant: true,
        );
        expect(edited.title, 'First Notice (Updated)');
        expect(edited.message, 'Updated details.');
        expect(edited.category, AnnouncementCategory.hostelRules);
        expect(edited.isImportant, isTrue);
        expect(edited.updatedAt, tick);

        store.deleteAnnouncement(newer.id, wardenId: 'demo-warden-1');
        expect(store.publishedAnnouncements.map((a) => a.id), [older.id]);
      },
    );

    test('validates required title and message on create and update', () {
      final store = AnnouncementStore(includeSampleData: false);

      expect(
        () => store.createAnnouncement(
          title: '   ',
          message: 'Valid message',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
        ),
        throwsArgumentError,
      );
      expect(
        () => store.createAnnouncement(
          title: 'Valid title',
          message: '   ',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
        ),
        throwsArgumentError,
      );

      final created = store.createAnnouncement(
        title: 'Valid title',
        message: 'Valid message',
        category: AnnouncementCategory.general,
        authorId: 'demo-warden-1',
      );

      expect(
        () => store.updateAnnouncement(
          created.id,
          wardenId: 'demo-warden-1',
          title: '   ',
        ),
        throwsArgumentError,
      );
      expect(
        () => store.updateAnnouncement(
          created.id,
          wardenId: 'demo-warden-1',
          message: '',
        ),
        throwsArgumentError,
      );
    });

    test('enforces per-warden ownership on drafts, edits, deletes, publishes, and creation', () {
      final store = AnnouncementStore(
        includeSampleData: true,
        authorizedPublisherIds: const {'demo-warden-1', 'demo-warden-2'},
      );

      // Authorized Warden A creates under their own ID; mismatched ID is rejected.
      final draftA = store.createAnnouncement(
        title: 'Warden A Draft',
        message: 'Owned strictly by demo-warden-1.',
        category: AnnouncementCategory.maintenance,
        authorId: 'demo-warden-1',
        wardenId: 'demo-warden-1',
        status: AnnouncementStatus.draft,
      );
      final publishedA = store.createAnnouncement(
        title: 'Warden A Published',
        message: 'Visible to wardens and students, editable only by Warden A.',
        category: AnnouncementCategory.general,
        authorId: 'demo-warden-1',
        wardenId: 'demo-warden-1',
        status: AnnouncementStatus.published,
      );
      expect(
        () => store.createAnnouncement(
          title: 'Spoofed Notice',
          message: 'Should fail.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-2',
          wardenId: 'demo-warden-1',
        ),
        throwsStateError,
      );

      // Unauthorized warden cannot create announcements.
      expect(
        () => store.createAnnouncement(
          title: 'Unauthorized Create',
          message: 'Should fail.',
          category: AnnouncementCategory.general,
          authorId: 'unauthorized-warden',
        ),
        throwsStateError,
      );

      // Store-level listing: Warden B sees permitted Published notices (sample + publishedA),
      // but NEVER Warden A's Draft.
      final visibleToB = store.noticesForWarden(wardenId: 'demo-warden-2');
      expect(visibleToB.any((a) => a.id == draftA.id), isFalse);
      expect(visibleToB.any((a) => a.id == publishedA.id), isTrue);
      expect(visibleToB.any((a) => a.isSampleData), isTrue);

      // Warden B cannot publish, edit, or delete Warden A's Draft or Published notices.
      expect(
        () => store.publishDraft(draftA.id, wardenId: 'demo-warden-2'),
        throwsStateError,
      );
      expect(
        () => store.updateAnnouncement(
          draftA.id,
          wardenId: 'demo-warden-2',
          title: 'Tampered Draft',
        ),
        throwsStateError,
      );
      expect(
        () => store.updateAnnouncement(
          publishedA.id,
          wardenId: 'demo-warden-2',
          title: 'Tampered Published',
        ),
        throwsStateError,
      );
      expect(
        () => store.deleteAnnouncement(draftA.id, wardenId: 'demo-warden-2'),
        throwsStateError,
      );
      expect(
        () =>
            store.deleteAnnouncement(publishedA.id, wardenId: 'demo-warden-2'),
        throwsStateError,
      );
      expect(
        store.canWardenManageAnnouncement('demo-warden-2', draftA),
        isFalse,
      );
      expect(
        store.canWardenManageAnnouncement('demo-warden-2', publishedA),
        isFalse,
      );

      // Sample notices cannot be modified or deleted by ordinary authorized wardens.
      final sampleNotice = store.publishedAnnouncements.firstWhere(
        (a) => a.isSampleData,
      );
      expect(sampleNotice.isSampleData, isTrue);
      expect(
        store.canWardenManageAnnouncement('demo-warden-1', sampleNotice),
        isFalse,
      );
      expect(
        () => store.updateAnnouncement(
          sampleNotice.id,
          wardenId: 'demo-warden-1',
          title: 'Modified Sample',
        ),
        throwsStateError,
      );
      expect(
        () => store.deleteAnnouncement(
          sampleNotice.id,
          wardenId: 'demo-warden-1',
        ),
        throwsStateError,
      );
      expect(
        () => store.publishDraft(sampleNotice.id, wardenId: 'demo-warden-1'),
        throwsStateError,
      );

      // Student visibility still excludes Drafts and keeps Published notices.
      expect(
        store.publishedAnnouncements.any((a) => a.id == draftA.id),
        isFalse,
      );
      expect(
        store.publishedAnnouncements.any((a) => a.id == publishedA.id),
        isTrue,
      );

      // Owner actions by Warden A still work.
      final publishedDraftA = store.publishDraft(
        draftA.id,
        wardenId: 'demo-warden-1',
      );
      expect(publishedDraftA.status, AnnouncementStatus.published);
      final updatedA = store.updateAnnouncement(
        publishedDraftA.id,
        wardenId: 'demo-warden-1',
        title: 'Warden A Updated',
      );
      expect(updatedA.title, 'Warden A Updated');
      store.deleteAnnouncement(publishedA.id, wardenId: 'demo-warden-1');
      expect(
        store.publishedAnnouncements.any((a) => a.id == publishedA.id),
        isFalse,
      );
      expect(
        store.publishedAnnouncements.any((a) => a.id == draftA.id),
        isTrue,
      );
    });

    test(
      'enforces per-warden ownership on drafts, edits, deletes, publishes, and creation',
      () {
        final store = AnnouncementStore(
          includeSampleData: true,
          authorizedPublisherIds: const {'demo-warden-1', 'demo-warden-2'},
        );

        // Authorized Warden A creates under their own ID; mismatched ID is rejected.
        final draftA = store.createAnnouncement(
          title: 'Warden A Draft',
          message: 'Owned strictly by demo-warden-1.',
          category: AnnouncementCategory.maintenance,
          authorId: 'demo-warden-1',
          wardenId: 'demo-warden-1',
          status: AnnouncementStatus.draft,
        );
        final publishedA = store.createAnnouncement(
          title: 'Warden A Published',
          message: 'Visible to wardens and students, editable only by Warden A.',
          category: AnnouncementCategory.general,
          authorId: 'demo-warden-1',
          wardenId: 'demo-warden-1',
          status: AnnouncementStatus.published,
        );
        expect(
          () => store.createAnnouncement(
            title: 'Spoofed Notice',
            message: 'Should fail.',
            category: AnnouncementCategory.general,
            authorId: 'demo-warden-2',
            wardenId: 'demo-warden-1',
          ),
          throwsStateError,
        );

        // Unauthorized warden cannot create announcements.
        expect(
          () => store.createAnnouncement(
            title: 'Unauthorized Create',
            message: 'Should fail.',
            category: AnnouncementCategory.general,
            authorId: 'unauthorized-warden',
          ),
          throwsStateError,
        );

        // Store-level listing: Warden B sees permitted Published notices (sample + publishedA),
        // but NEVER Warden A's Draft.
        final visibleToB = store.noticesForWarden(wardenId: 'demo-warden-2');
        expect(visibleToB.any((a) => a.id == draftA.id), isFalse);
        expect(visibleToB.any((a) => a.id == publishedA.id), isTrue);
        expect(visibleToB.any((a) => a.isSampleData), isTrue);

        // Warden B cannot publish, edit, or delete Warden A's Draft or Published notices.
        expect(
          () => store.publishDraft(draftA.id, wardenId: 'demo-warden-2'),
          throwsStateError,
        );
        expect(
          () => store.updateAnnouncement(
            draftA.id,
            wardenId: 'demo-warden-2',
            title: 'Tampered Draft',
          ),
          throwsStateError,
        );
        expect(
          () => store.updateAnnouncement(
            publishedA.id,
            wardenId: 'demo-warden-2',
            title: 'Tampered Published',
          ),
          throwsStateError,
        );
        expect(
          () => store.deleteAnnouncement(draftA.id, wardenId: 'demo-warden-2'),
          throwsStateError,
        );
        expect(
          () => store.deleteAnnouncement(publishedA.id, wardenId: 'demo-warden-2'),
          throwsStateError,
        );
        expect(store.canWardenManageAnnouncement('demo-warden-2', draftA), isFalse);
        expect(store.canWardenManageAnnouncement('demo-warden-2', publishedA), isFalse);

        // Sample notices cannot be modified or deleted by ordinary authorized wardens.
        final sampleNotice = store.publishedAnnouncements.firstWhere(
          (a) => a.isSampleData,
        );
        expect(sampleNotice.isSampleData, isTrue);
        expect(
          store.canWardenManageAnnouncement('demo-warden-1', sampleNotice),
          isFalse,
        );
        expect(
          () => store.updateAnnouncement(
            sampleNotice.id,
            wardenId: 'demo-warden-1',
            title: 'Modified Sample',
          ),
          throwsStateError,
        );
        expect(
          () => store.deleteAnnouncement(
            sampleNotice.id,
            wardenId: 'demo-warden-1',
          ),
          throwsStateError,
        );
        expect(
          () => store.publishDraft(
            sampleNotice.id,
            wardenId: 'demo-warden-1',
          ),
          throwsStateError,
        );

        // Student visibility still excludes Drafts and keeps Published notices.
        expect(store.publishedAnnouncements.any((a) => a.id == draftA.id), isFalse);
        expect(store.publishedAnnouncements.any((a) => a.id == publishedA.id), isTrue);

        // Owner actions by Warden A still work.
        final publishedDraftA = store.publishDraft(
          draftA.id,
          wardenId: 'demo-warden-1',
        );
        expect(publishedDraftA.status, AnnouncementStatus.published);
        final updatedA = store.updateAnnouncement(
          publishedDraftA.id,
          wardenId: 'demo-warden-1',
          title: 'Warden A Updated',
        );
        expect(updatedA.title, 'Warden A Updated');
        store.deleteAnnouncement(publishedA.id, wardenId: 'demo-warden-1');
        expect(
          store.publishedAnnouncements.any((a) => a.id == publishedA.id),
          isFalse,
        );
        expect(
          store.publishedAnnouncements.any((a) => a.id == draftA.id),
          isTrue,
        );
      },
    );
  });
}
