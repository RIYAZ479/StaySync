import 'package:flutter/foundation.dart';

import '../models/complaint.dart';

/// In-memory frontend demo store for student complaints with default-deny
/// visibility and authorization checks.
///
/// Backend authorization and group membership tables will replace these
/// explicit ID/group checks in a future phase.
class ComplaintStore extends ChangeNotifier {
  ComplaintStore({bool includeSampleData = true}) {
    if (includeSampleData) {
      _complaints.addAll(_buildSampleComplaints());
    }
  }

  static final ComplaintStore instance = ComplaintStore();

  final List<Complaint> _complaints = [];
  int _nextSequence = 1001;

  /// Default-deny visibility check for a student viewing [complaint].
  bool canStudentView(
    Complaint complaint, {
    required String studentId,
    Set<String> memberGroupIds = const {},
  }) {
    final normalizedStudentId = studentId.trim();
    if (normalizedStudentId.isEmpty) {
      return false;
    }

    if (complaint.submitterId == normalizedStudentId) {
      return true;
    }

    if (complaint.visibility == ComplaintVisibility.private) {
      return false;
    }

    if (complaint.allowedMemberIds.contains(normalizedStudentId)) {
      return true;
    }

    if (complaint.groupId != null &&
        memberGroupIds.contains(complaint.groupId)) {
      return true;
    }

    return false;
  }

  /// Default-deny authorization check for a warden viewing or updating [complaint].
  bool canWardenView(Complaint complaint, {required String wardenId}) {
    final normalizedWardenId = wardenId.trim();
    if (normalizedWardenId.isEmpty) {
      return false;
    }
    return complaint.authorizedWardenIds.contains(normalizedWardenId);
  }

  /// Complaints visible to the given student under private/group rules.
  List<Complaint> complaintsForStudent({
    required String studentId,
    Set<String> memberGroupIds = const {},
  }) {
    return List.unmodifiable(
      _complaints.where(
        (complaint) => canStudentView(
          complaint,
          studentId: studentId,
          memberGroupIds: memberGroupIds,
        ),
      ),
    );
  }

  /// Complaints visible only to the explicitly authorized warden.
  List<Complaint> complaintsForWarden({required String wardenId}) {
    return List.unmodifiable(
      _complaints.where(
        (complaint) => canWardenView(complaint, wardenId: wardenId),
      ),
    );
  }

  /// Finds a complaint by ID only if the student is allowed to see it.
  Complaint? findVisibleToStudent(
    String complaintId, {
    required String studentId,
    Set<String> memberGroupIds = const {},
  }) {
    for (final complaint in _complaints) {
      if (complaint.id == complaintId &&
          canStudentView(
            complaint,
            studentId: studentId,
            memberGroupIds: memberGroupIds,
          )) {
        return complaint;
      }
    }
    return null;
  }

  /// Finds a complaint by ID only if [wardenId] is explicitly authorized.
  Complaint? findVisibleToWarden(
    String complaintId, {
    required String wardenId,
  }) {
    for (final complaint in _complaints) {
      if (complaint.id == complaintId &&
          canWardenView(complaint, wardenId: wardenId)) {
        return complaint;
      }
    }
    return null;
  }

  /// Submits a new complaint starting in [ComplaintStatus.submitted].
  Complaint submitComplaint({
    required String subject,
    required String description,
    required ComplaintCategory category,
    required ComplaintVisibility visibility,
    required String submitterId,
    String? groupId,
    List<String> allowedMemberIds = const [],
    List<String> authorizedWardenIds = const [],
  }) {
    final trimmedSubject = subject.trim();
    final trimmedDescription = description.trim();
    final trimmedSubmitter = submitterId.trim();

    if (trimmedSubject.isEmpty) {
      throw ArgumentError('Complaint subject is required.');
    }
    if (trimmedDescription.isEmpty) {
      throw ArgumentError('Complaint description is required.');
    }
    if (trimmedSubmitter.isEmpty) {
      throw ArgumentError('Submitter ID is required.');
    }

    final trimmedGroupId = groupId?.trim();
    final complaint = Complaint(
      id: 'CMP-${_nextSequence++}',
      subject: trimmedSubject,
      description: trimmedDescription,
      category: category,
      visibility: visibility,
      submitterId: trimmedSubmitter,
      groupId:
          (visibility == ComplaintVisibility.group &&
              trimmedGroupId != null &&
              trimmedGroupId.isNotEmpty)
          ? trimmedGroupId
          : null,
      allowedMemberIds: visibility == ComplaintVisibility.group
          ? List.unmodifiable(allowedMemberIds)
          : const [],
      authorizedWardenIds: List.unmodifiable(authorizedWardenIds),
      submittedAt: DateTime.now(),
      status: ComplaintStatus.submitted,
      isSampleData: false,
    );

    _complaints.insert(0, complaint);
    notifyListeners();
    return complaint;
  }

  /// Updates complaint status and resolution notes only if [wardenId] is authorized.
  Complaint updateComplaintStatus(
    String complaintId, {
    required String wardenId,
    required ComplaintStatus newStatus,
    String? resolutionNotes,
  }) {
    final index = _complaints.indexWhere((c) => c.id == complaintId);
    if (index == -1) {
      throw StateError('Complaint "$complaintId" was not found.');
    }

    final existing = _complaints[index];
    if (!canWardenView(existing, wardenId: wardenId)) {
      throw StateError(
        'Warden "$wardenId" is not authorized to update "$complaintId".',
      );
    }

    if (!_isValidTransition(existing.status, newStatus)) {
      throw StateError(
        'Cannot change complaint status from ${existing.status.label} to ${newStatus.label}.',
      );
    }

    final trimmedNotes = resolutionNotes?.trim();
    if (newStatus == ComplaintStatus.resolved &&
        (trimmedNotes == null || trimmedNotes.isEmpty)) {
      throw ArgumentError(
        'Resolution notes are required when resolving a complaint.',
      );
    }

    final now = DateTime.now();
    final updated = existing.copyWith(
      status: newStatus,
      resolutionNotes: (trimmedNotes == null || trimmedNotes.isEmpty)
          ? existing.resolutionNotes
          : trimmedNotes,
      updatedAt: now,
      resolvedAt: newStatus == ComplaintStatus.resolved
          ? now
          : existing.resolvedAt,
    );

    _complaints[index] = updated;
    notifyListeners();
    return updated;
  }

  static bool _isValidTransition(
    ComplaintStatus current,
    ComplaintStatus next,
  ) {
    return switch (current) {
      ComplaintStatus.submitted => next == ComplaintStatus.inProgress,
      ComplaintStatus.inProgress => next == ComplaintStatus.resolved,
      ComplaintStatus.resolved => false,
    };
  }

  @visibleForTesting
  void resetForTesting({bool includeSampleData = true}) {
    _complaints.clear();
    _nextSequence = 1001;
    if (includeSampleData) {
      _complaints.addAll(_buildSampleComplaints());
    }
    notifyListeners();
  }

  static List<Complaint> _buildSampleComplaints() {
    final now = DateTime.now();
    return [
      Complaint(
        id: 'SAMPLE-CMP-103',
        subject: 'Study lamp socket sparking',
        description:
            'Sample demo complaint: Power socket near the study desk is loose.',
        category: ComplaintCategory.electricity,
        visibility: ComplaintVisibility.private,
        submitterId: 'demo-student',
        authorizedWardenIds: const ['demo-warden-1'],
        submittedAt: now.subtract(const Duration(hours: 5)),
        status: ComplaintStatus.inProgress,
        resolutionNotes: 'Electrician scheduled for inspection.',
        updatedAt: now.subtract(const Duration(hours: 2)),
        isSampleData: true,
      ),
      Complaint(
        id: 'SAMPLE-CMP-102',
        subject: 'Second-floor Wi-Fi drops frequently',
        description:
            'Sample demo group complaint: Router signal drops every evening.',
        category: ComplaintCategory.wifiInternet,
        visibility: ComplaintVisibility.group,
        submitterId: 'demo-student-2',
        groupId: 'demo-wing-a',
        allowedMemberIds: const ['demo-student'],
        authorizedWardenIds: const ['demo-warden-1'],
        submittedAt: now.subtract(const Duration(days: 2)),
        status: ComplaintStatus.resolved,
        resolutionNotes: 'Access point restarted and firmware updated.',
        updatedAt: now.subtract(const Duration(days: 1)),
        resolvedAt: now.subtract(const Duration(days: 1)),
        isSampleData: true,
      ),
      Complaint(
        id: 'SAMPLE-CMP-101',
        subject: 'Private room lock issue',
        description:
            'Sample demo private complaint belonging to another student.',
        category: ComplaintCategory.roomMaintenance,
        visibility: ComplaintVisibility.private,
        submitterId: 'demo-student-2',
        authorizedWardenIds: const ['demo-warden-2'],
        submittedAt: now.subtract(const Duration(days: 3)),
        status: ComplaintStatus.submitted,
        isSampleData: true,
      ),
    ];
  }
}
