import 'package:flutter/foundation.dart';

import '../models/announcement.dart';

/// In-memory frontend store for hostel announcements with default-deny
/// warden publishing authorization.
///
/// Kept independent from GatepassStore and ComplaintStore. Backend
/// authorization and persistent storage will replace this in a future phase.
class AnnouncementStore extends ChangeNotifier {
  AnnouncementStore({
    bool includeSampleData = true,
    Set<String> authorizedPublisherIds = const {'demo-warden-1'},
    DateTime Function()? clock,
  }) : _authorizedPublisherIds = Set<String>.from(authorizedPublisherIds),
       _clock = clock ?? DateTime.now {
    if (includeSampleData) {
      _announcements.addAll(_buildSampleAnnouncements(_clock()));
    }
  }

  static final AnnouncementStore instance = AnnouncementStore();

  final List<Announcement> _announcements = [];
  Set<String> _authorizedPublisherIds;
  DateTime Function() _clock;
  int _nextSequence = 1001;

  /// Default-deny authorization check for creating or listing announcements.
  bool canWardenPublish(String wardenId) {
    final normalized = wardenId.trim();
    if (normalized.isEmpty) {
      return false;
    }
    return _authorizedPublisherIds.contains(normalized);
  }

  /// Returns true only when [wardenId] is an authorized publisher who owns
  /// the non-sample [announcement].
  bool canWardenManageAnnouncement(String wardenId, Announcement announcement) {
    final normalized = wardenId.trim();
    if (!canWardenPublish(normalized)) {
      return false;
    }
    if (announcement.isSampleData) {
      return false;
    }
    return announcement.authorId == normalized;
  }

  /// Student-facing announcements: only [AnnouncementStatus.published],
  /// sorted newest first. Drafts are never exposed.
  List<Announcement> get publishedAnnouncements {
    final published = _announcements
        .where((a) => a.status == AnnouncementStatus.published)
        .toList();
    published.sort((a, b) {
      final aTime = a.publishedAt ?? a.createdAt;
      final bTime = b.publishedAt ?? b.createdAt;
      final cmp = bTime.compareTo(aTime);
      if (cmp != 0) {
        return cmp;
      }
      return b.id.compareTo(a.id);
    });
    return List.unmodifiable(published);
  }

  /// Warden-facing announcements for authorized publishers:
  /// all Published notices plus only the caller's own Draft notices.
  List<Announcement> noticesForWarden({required String wardenId}) {
    final normalizedWardenId = wardenId.trim();
    if (!canWardenPublish(normalizedWardenId)) {
      return const [];
    }
    final list = _announcements.where((a) {
      if (a.status == AnnouncementStatus.published) {
        return true;
      }
      return a.authorId == normalizedWardenId;
    }).toList();
    list.sort((a, b) {
      final aTime = a.updatedAt ?? a.publishedAt ?? a.createdAt;
      final bTime = b.updatedAt ?? b.publishedAt ?? b.createdAt;
      final cmp = bTime.compareTo(aTime);
      if (cmp != 0) {
        return cmp;
      }
      return b.id.compareTo(a.id);
    });
    return List.unmodifiable(list);
  }

  /// Creates a Draft or Published announcement after verifying publisher
  /// authorization, non-impersonated ownership, and required fields.
  Announcement createAnnouncement({
    required String title,
    required String message,
    required AnnouncementCategory category,
    required String authorId,
    String? wardenId,
    String? authorLabel,
    bool isImportant = false,
    AnnouncementStatus status = AnnouncementStatus.published,
  }) {
    final normalizedAuthor = authorId.trim();
    final actingWarden = (wardenId ?? normalizedAuthor).trim();
    if (!canWardenPublish(actingWarden)) {
      throw StateError(
        'Warden "$actingWarden" is not authorized to publish announcements.',
      );
    }
    if (normalizedAuthor != actingWarden) {
      throw StateError(
        'Warden "$actingWarden" cannot create announcements under another warden ID "$normalizedAuthor".',
      );
    }

    final trimmedTitle = title.trim();
    final trimmedMessage = message.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError('Announcement title is required.');
    }
    if (trimmedMessage.isEmpty) {
      throw ArgumentError('Announcement message is required.');
    }

    final now = _clock();
    final trimmedLabel = authorLabel?.trim();
    final announcement = Announcement(
      id: 'ANN-${_nextSequence++}',
      title: trimmedTitle,
      message: trimmedMessage,
      category: category,
      isImportant: isImportant,
      status: status,
      authorId: normalizedAuthor,
      authorLabel: (trimmedLabel == null || trimmedLabel.isEmpty)
          ? 'Hostel Warden ($normalizedAuthor)'
          : trimmedLabel,
      createdAt: now,
      publishedAt: status == AnnouncementStatus.published ? now : null,
      isSampleData: false,
    );

    _announcements.insert(0, announcement);
    notifyListeners();
    return announcement;
  }

  /// Enforces publisher authorization, non-sample protection, and ownership.
  int _requireAuthorizedEditableIndex(
    String id, {
    required String wardenId,
    required String actionVerb,
  }) {
    final normalizedWarden = wardenId.trim();
    if (!canWardenPublish(normalizedWarden)) {
      throw StateError(
        'Warden "$normalizedWarden" is not authorized to $actionVerb announcements.',
      );
    }

    final index = _announcements.indexWhere((a) => a.id == id);
    if (index == -1) {
      throw StateError('Announcement "$id" was not found.');
    }

    final existing = _announcements[index];
    if (existing.isSampleData) {
      throw StateError('Sample announcements cannot be modified or deleted.');
    }
    if (existing.authorId != normalizedWarden) {
      throw StateError(
        'Warden "$normalizedWarden" can only $actionVerb their own announcements.',
      );
    }
    return index;
  }

  /// Publishes an existing Draft announcement owned by [wardenId].
  Announcement publishDraft(String id, {required String wardenId}) {
    final index = _requireAuthorizedEditableIndex(
      id,
      wardenId: wardenId,
      actionVerb: 'publish',
    );

    final existing = _announcements[index];
    if (existing.status == AnnouncementStatus.published) {
      throw StateError('Announcement "$id" is already published.');
    }

    final now = _clock();
    final updated = existing.copyWith(
      status: AnnouncementStatus.published,
      publishedAt: now,
      updatedAt: now,
    );

    _announcements[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Updates an existing non-sample announcement owned by [wardenId].
  Announcement updateAnnouncement(
    String id, {
    required String wardenId,
    String? title,
    String? message,
    AnnouncementCategory? category,
    bool? isImportant,
  }) {
    final index = _requireAuthorizedEditableIndex(
      id,
      wardenId: wardenId,
      actionVerb: 'edit',
    );

    final trimmedTitle = title?.trim();
    final trimmedMessage = message?.trim();
    if (title != null && trimmedTitle!.isEmpty) {
      throw ArgumentError('Announcement title is required.');
    }
    if (message != null && trimmedMessage!.isEmpty) {
      throw ArgumentError('Announcement message is required.');
    }

    final existing = _announcements[index];
    final updated = existing.copyWith(
      title: trimmedTitle ?? existing.title,
      message: trimmedMessage ?? existing.message,
      category: category ?? existing.category,
      isImportant: isImportant ?? existing.isImportant,
      updatedAt: _clock(),
    );

    _announcements[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Deletes a non-sample announcement owned by [wardenId].
  void deleteAnnouncement(String id, {required String wardenId}) {
    final index = _requireAuthorizedEditableIndex(
      id,
      wardenId: wardenId,
      actionVerb: 'delete',
    );

    _announcements.removeAt(index);
    notifyListeners();
  }

  @visibleForTesting
  void resetForTesting({
    bool includeSampleData = true,
    Set<String> authorizedPublisherIds = const {'demo-warden-1'},
    DateTime Function()? clock,
  }) {
    _announcements.clear();
    _authorizedPublisherIds = Set<String>.from(authorizedPublisherIds);
    _clock = clock ?? DateTime.now;
    _nextSequence = 1001;
    if (includeSampleData) {
      _announcements.addAll(_buildSampleAnnouncements(_clock()));
    }
    notifyListeners();
  }

  static List<Announcement> _buildSampleAnnouncements(DateTime now) {
    return [
      Announcement(
        id: 'SAMPLE-ANN-103',
        title: 'Hostel Maintenance Notice',
        message: 'Sample notice: Water tank maintenance is scheduled in Block A this Sunday from 10:00 AM to 1:00 PM.',
        category: AnnouncementCategory.maintenance,
        isImportant: false,
        status: AnnouncementStatus.published,
        authorId: 'sample-demo',
        authorLabel: 'Sample Demo Notice',
        createdAt: now.subtract(const Duration(hours: 6)),
        publishedAt: now.subtract(const Duration(hours: 6)),
        isSampleData: true,
      ),
      Announcement(
        id: 'SAMPLE-ANN-102',
        title: 'Mess Timing Update',
        message: 'Sample notice: Weekend dinner will be served from 7:30 PM to 9:30 PM in the main dining hall.',
        category: AnnouncementCategory.general,
        isImportant: false,
        status: AnnouncementStatus.published,
        authorId: 'sample-demo',
        authorLabel: 'Sample Demo Notice',
        createdAt: now.subtract(const Duration(days: 1)),
        publishedAt: now.subtract(const Duration(days: 1)),
        isSampleData: true,
      ),
      Announcement(
        id: 'SAMPLE-ANN-101',
        title: 'Important Hostel Announcement',
        message: 'Sample notice: Normal outings between 4:30 PM and 6:30 PM continue to use the physical register at the gate.',
        category: AnnouncementCategory.hostelRules,
        isImportant: true,
        status: AnnouncementStatus.published,
        authorId: 'sample-demo',
        authorLabel: 'Sample Demo Notice',
        createdAt: now.subtract(const Duration(days: 2)),
        publishedAt: now.subtract(const Duration(days: 2)),
        isSampleData: true,
      ),
    ];
  }
}
