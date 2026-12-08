import 'package:flutter/foundation.dart';

import '../models/gatepass_request.dart';

/// In-memory session store for student gatepass requests, extensions, and warden reviews.
class GatepassStore extends ChangeNotifier {
  GatepassStore({bool includeSampleHistory = true}) {
    if (includeSampleHistory) {
      _requests.addAll(_buildSampleRequests());
    }
  }

  static final GatepassStore instance = GatepassStore();

  final List<GatepassRequest> _requests = [];
  int _nextSequence = 1001;
  int _nextPassSequence = 1001;
  int _nextExtensionSequence = 1001;

  List<GatepassRequest> get requests => List.unmodifiable(_requests);

  /// All requests currently awaiting manual warden review.
  List<GatepassRequest> get pendingRequests => List.unmodifiable(
    _requests.where((r) => r.status == GatepassStatus.pending),
  );

  /// Requests submitted during the current frontend session (excluding sample entries).
  List<GatepassRequest> get sessionRequests =>
      List.unmodifiable(_requests.where((r) => !r.isSampleData));

  /// Latest session request, if the student has submitted one.
  GatepassRequest? get latestSessionRequest =>
      sessionRequests.isEmpty ? null : sessionRequests.first;

  /// Latest approved non-sample pass for the current session student, if any.
  GatepassRequest? get activeApprovedSessionPass {
    for (final request in sessionRequests) {
      if (request.status == GatepassStatus.approved &&
          request.passNumber != null) {
        return request;
      }
    }
    return null;
  }

  /// Finds a gatepass request by [requestNumber], or `null` if not found.
  GatepassRequest? findRequest(String requestNumber) {
    for (final request in _requests) {
      if (request.requestNumber == requestNumber) {
        return request;
      }
    }
    return null;
  }

  /// All extension requests linked to a specific gatepass (newest first).
  List<GatepassExtension> extensionsForGatepass(String requestNumber) {
    final request = findRequest(requestNumber);
    if (request == null) {
      return const [];
    }
    return List.unmodifiable(request.extensions);
  }

  /// All extension requests across all gatepasses (newest first).
  List<GatepassExtension> get allExtensions {
    final result = <GatepassExtension>[];
    for (final request in _requests) {
      result.addAll(request.extensions);
    }
    result.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
    return List.unmodifiable(result);
  }

  /// Pending extension requests awaiting manual warden review.
  List<GatepassExtension> get pendingExtensions => List.unmodifiable(
    allExtensions.where((ext) => ext.status == GatepassStatus.pending),
  );

  /// Checks whether an outing falls entirely within the normal 4:30 PM – 6:30 PM
  /// same-day window, which must use the physical register instead of a digital pass.
  static bool isNormalOutingWindow(
    DateTime departureAt,
    DateTime expectedReturnAt,
  ) {
    final bool sameDay =
        departureAt.year == expectedReturnAt.year &&
        departureAt.month == expectedReturnAt.month &&
        departureAt.day == expectedReturnAt.day;
    if (!sameDay) {
      return false;
    }

    final int departureMinutes = departureAt.hour * 60 + departureAt.minute;
    final int returnMinutes =
        expectedReturnAt.hour * 60 + expectedReturnAt.minute;
    const int windowStartMinutes = 16 * 60 + 30; // 4:30 PM
    const int windowEndMinutes = 18 * 60 + 30; // 6:30 PM

    return departureMinutes >= windowStartMinutes &&
        returnMinutes <= windowEndMinutes;
  }

  /// Submits a new extended outing request. Always starts as [GatepassStatus.pending].
  GatepassRequest submitRequest({
    required String destination,
    required String reason,
    required DateTime departureAt,
    required DateTime expectedReturnAt,
  }) {
    final request = GatepassRequest(
      requestNumber: 'REQ-${_nextSequence++}',
      destination: destination.trim(),
      reason: reason.trim(),
      departureAt: departureAt,
      expectedReturnAt: expectedReturnAt,
      status: GatepassStatus.pending,
      createdAt: DateTime.now(),
      isSampleData: false,
    );

    _requests.insert(0, request);
    notifyListeners();
    return request;
  }

  /// Manually approves a pending request and generates a unique `GP-YYYY-XXXX` pass number.
  GatepassRequest approveRequest(String requestNumber, {String? remarks}) {
    final index = _indexForPendingRequest(requestNumber);
    final existing = _requests[index];
    final trimmedRemarks = remarks?.trim();
    final updated = existing.copyWith(
      status: GatepassStatus.approved,
      passNumber: _generateUniquePassNumber(),
      remarks: (trimmedRemarks == null || trimmedRemarks.isEmpty)
          ? existing.remarks
          : trimmedRemarks,
      reviewedAt: DateTime.now(),
    );

    _requests[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Manually rejects a pending request with a mandatory reason.
  GatepassRequest rejectRequest(
    String requestNumber, {
    required String reason,
  }) {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Rejection reason is required.');
    }

    final index = _indexForPendingRequest(requestNumber);
    final existing = _requests[index];
    final updated = existing.copyWith(
      status: GatepassStatus.rejected,
      clearPassNumber: true,
      remarks: trimmedReason,
      reviewedAt: DateTime.now(),
    );

    _requests[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Submits a separate return-time extension for an already-approved, non-sample gatepass.
  ///
  /// Starts as [GatepassStatus.pending] and never alters [GatepassRequest.expectedReturnAt]
  /// or [GatepassRequest.effectiveReturnAt].
  GatepassExtension submitExtensionRequest({
    required String requestNumber,
    required DateTime requestedReturnAt,
    required String reason,
  }) {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Extension reason is required.');
    }

    final index = _requests.indexWhere((r) => r.requestNumber == requestNumber);
    if (index == -1) {
      throw StateError('Gatepass request "$requestNumber" was not found.');
    }

    final existing = _requests[index];
    if (existing.isSampleData) {
      throw StateError('Sample demo gatepasses cannot be extended.');
    }
    if (existing.status != GatepassStatus.approved ||
        existing.passNumber == null) {
      throw StateError('Only an approved gatepass can request an extension.');
    }
    if (existing.hasPendingExtension) {
      throw StateError(
        'A pending extension request already exists for "$requestNumber".',
      );
    }
    if (!requestedReturnAt.isAfter(existing.effectiveReturnAt)) {
      throw ArgumentError(
        'Requested return time must be later than the current effective return deadline.',
      );
    }

    final extension = GatepassExtension(
      extensionNumber: 'EXT-${_nextExtensionSequence++}',
      requestNumber: requestNumber,
      requestedReturnAt: requestedReturnAt,
      reason: trimmedReason,
      status: GatepassStatus.pending,
      requestedAt: DateTime.now(),
    );

    _requests[index] = existing.copyWith(
      extensions: [extension, ...existing.extensions],
    );
    notifyListeners();
    return extension;
  }

  /// Manually approves a pending extension and updates the parent pass's [extendedReturnAt].
  GatepassExtension approveExtension(String extensionNumber) {
    final match = _findPendingExtension(extensionNumber);
    final updatedExtension = match.extension.copyWith(
      status: GatepassStatus.approved,
      reviewedAt: DateTime.now(),
    );

    final updatedExtensions = List<GatepassExtension>.from(
      match.request.extensions,
    );
    updatedExtensions[match.extensionIndex] = updatedExtension;

    _requests[match.requestIndex] = match.request.copyWith(
      extendedReturnAt: updatedExtension.requestedReturnAt,
      extensions: updatedExtensions,
    );
    notifyListeners();
    return updatedExtension;
  }

  /// Manually rejects a pending extension with a mandatory reason.
  ///
  /// Preserves the parent pass's original/current effective return deadline.
  GatepassExtension rejectExtension(
    String extensionNumber, {
    required String reason,
  }) {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Rejection reason is required.');
    }

    final match = _findPendingExtension(extensionNumber);
    final updatedExtension = match.extension.copyWith(
      status: GatepassStatus.rejected,
      rejectionReason: trimmedReason,
      reviewedAt: DateTime.now(),
    );

    final updatedExtensions = List<GatepassExtension>.from(
      match.request.extensions,
    );
    updatedExtensions[match.extensionIndex] = updatedExtension;

    _requests[match.requestIndex] = match.request.copyWith(
      extensions: updatedExtensions,
    );
    notifyListeners();
    return updatedExtension;
  }

  _ExtensionMatch _findPendingExtension(String extensionNumber) {
    for (int rIdx = 0; rIdx < _requests.length; rIdx++) {
      final request = _requests[rIdx];
      for (int eIdx = 0; eIdx < request.extensions.length; eIdx++) {
        final ext = request.extensions[eIdx];
        if (ext.extensionNumber == extensionNumber) {
          if (ext.status != GatepassStatus.pending) {
            throw StateError(
              'Extension request "$extensionNumber" has already been reviewed.',
            );
          }
          return _ExtensionMatch(
            requestIndex: rIdx,
            extensionIndex: eIdx,
            request: request,
            extension: ext,
          );
        }
      }
    }
    throw StateError('Extension request "$extensionNumber" was not found.');
  }

  int _indexForPendingRequest(String requestNumber) {
    final index = _requests.indexWhere((r) => r.requestNumber == requestNumber);
    if (index == -1) {
      throw StateError('Gatepass request "$requestNumber" was not found.');
    }
    if (_requests[index].status != GatepassStatus.pending) {
      throw StateError(
        'Gatepass request "$requestNumber" has already been reviewed.',
      );
    }
    return index;
  }

  String _generateUniquePassNumber() {
    final year = DateTime.now().year;
    while (true) {
      final sequence = _nextPassSequence.toString().padLeft(4, '0');
      _nextPassSequence++;
      final candidate = 'GP-$year-$sequence';
      final alreadyUsed = _requests.any((r) => r.passNumber == candidate);
      if (!alreadyUsed) {
        return candidate;
      }
    }
  }

  @visibleForTesting
  void resetForTesting({bool includeSampleHistory = true}) {
    _requests.clear();
    _nextSequence = 1001;
    _nextPassSequence = 1001;
    _nextExtensionSequence = 1001;
    if (includeSampleHistory) {
      _requests.addAll(_buildSampleRequests());
    }
    notifyListeners();
  }

  static List<GatepassRequest> _buildSampleRequests() {
    final now = DateTime.now();
    return [
      GatepassRequest(
        requestNumber: 'SAMPLE-GP-103',
        destination: 'City Medical Center',
        reason: 'Dental follow-up appointment',
        departureAt: now.add(const Duration(days: 1, hours: 10)),
        expectedReturnAt: now.add(const Duration(days: 1, hours: 19)),
        status: GatepassStatus.pending,
        createdAt: now.subtract(const Duration(hours: 2)),
        isSampleData: true,
        remarks: 'Sample pending request awaiting warden review.',
      ),
      GatepassRequest(
        requestNumber: 'SAMPLE-GP-102',
        destination: 'Home (Weekend Visit)',
        reason: 'Family function at hometown',
        departureAt: now.subtract(const Duration(days: 5)),
        expectedReturnAt: now.subtract(const Duration(days: 3)),
        status: GatepassStatus.approved,
        createdAt: now.subtract(const Duration(days: 6)),
        isSampleData: true,
        passNumber: 'PASS-DEMO-204',
        remarks: 'Sample approved history entry.',
      ),
      GatepassRequest(
        requestNumber: 'SAMPLE-GP-101',
        destination: 'Central Railway Station',
        reason: 'Late evening outing',
        departureAt: now.subtract(const Duration(days: 10)),
        expectedReturnAt: now.subtract(const Duration(days: 10, hours: -3)),
        status: GatepassStatus.rejected,
        createdAt: now.subtract(const Duration(days: 11)),
        isSampleData: true,
        remarks: 'Sample rejected entry: Incomplete guardian confirmation.',
      ),
    ];
  }
}

class _ExtensionMatch {
  const _ExtensionMatch({
    required this.requestIndex,
    required this.extensionIndex,
    required this.request,
    required this.extension,
  });

  final int requestIndex;
  final int extensionIndex;
  final GatepassRequest request;
  final GatepassExtension extension;
}
