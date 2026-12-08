import 'package:flutter/material.dart';

/// Lifecycle statuses for a student gatepass request or time-extension request.
enum GatepassStatus {
  pending(
    label: 'Pending Approval',
    filterLabel: 'Pending',
    color: Color(0xFFD97706),
    icon: Icons.hourglass_top_rounded,
  ),
  approved(
    label: 'Approved',
    filterLabel: 'Approved',
    color: Color(0xFF059669),
    icon: Icons.check_circle_outline,
  ),
  rejected(
    label: 'Rejected',
    filterLabel: 'Rejected',
    color: Color(0xFFDC2626),
    icon: Icons.cancel_outlined,
  );

  const GatepassStatus({
    required this.label,
    required this.filterLabel,
    required this.color,
    required this.icon,
  });

  final String label;
  final String filterLabel;
  final Color color;
  final IconData icon;
}

/// Separate return-time extension request tied to an approved [GatepassRequest].
class GatepassExtension {
  const GatepassExtension({
    required this.extensionNumber,
    required this.requestNumber,
    required this.requestedReturnAt,
    required this.reason,
    required this.status,
    required this.requestedAt,
    this.rejectionReason,
    this.reviewedAt,
  });

  final String extensionNumber;
  final String requestNumber;
  final DateTime requestedReturnAt;
  final String reason;
  final GatepassStatus status;
  final DateTime requestedAt;
  final String? rejectionReason;
  final DateTime? reviewedAt;

  GatepassExtension copyWith({
    GatepassStatus? status,
    String? rejectionReason,
    DateTime? reviewedAt,
  }) {
    return GatepassExtension(
      extensionNumber: extensionNumber,
      requestNumber: requestNumber,
      requestedReturnAt: requestedReturnAt,
      reason: reason,
      status: status ?? this.status,
      requestedAt: requestedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }
}

/// Represents a student's extended outing gatepass request.
class GatepassRequest {
  const GatepassRequest({
    required this.requestNumber,
    required this.destination,
    required this.reason,
    required this.departureAt,
    required this.expectedReturnAt,
    required this.status,
    required this.createdAt,
    this.isSampleData = false,
    this.passNumber,
    this.remarks,
    this.reviewedAt,
    this.extendedReturnAt,
    this.extensions = const [],
  });

  final String requestNumber;
  final String destination;
  final String reason;
  final DateTime departureAt;

  /// Original approved/requested return deadline; never overwritten by extensions.
  final DateTime expectedReturnAt;
  final GatepassStatus status;
  final DateTime createdAt;

  /// Marks pre-populated demo history entries so they are never presented as real.
  final bool isSampleData;

  /// Only assigned after warden approval (never generated for pending/rejected requests).
  final String? passNumber;
  final String? remarks;
  final DateTime? reviewedAt;

  /// Updated return deadline populated only after manual warden extension approval.
  final DateTime? extendedReturnAt;

  /// Separate return-time extension requests linked to this gatepass (newest first).
  final List<GatepassExtension> extensions;

  /// Active approved return deadline; unaffected by pending or rejected extensions.
  DateTime get effectiveReturnAt => extendedReturnAt ?? expectedReturnAt;

  GatepassExtension? get latestExtension =>
      extensions.isEmpty ? null : extensions.first;

  bool get hasPendingExtension =>
      extensions.any((ext) => ext.status == GatepassStatus.pending);

  /// Returns a copy with updated review status, pass number, remarks, or extensions.
  GatepassRequest copyWith({
    GatepassStatus? status,
    String? passNumber,
    bool clearPassNumber = false,
    String? remarks,
    bool clearRemarks = false,
    DateTime? reviewedAt,
    DateTime? extendedReturnAt,
    List<GatepassExtension>? extensions,
  }) {
    return GatepassRequest(
      requestNumber: requestNumber,
      destination: destination,
      reason: reason,
      departureAt: departureAt,
      expectedReturnAt: expectedReturnAt,
      status: status ?? this.status,
      createdAt: createdAt,
      isSampleData: isSampleData,
      passNumber: clearPassNumber ? null : (passNumber ?? this.passNumber),
      remarks: clearRemarks ? null : (remarks ?? this.remarks),
      reviewedAt: reviewedAt ?? this.reviewedAt,
      extendedReturnAt: extendedReturnAt ?? this.extendedReturnAt,
      extensions: extensions ?? this.extensions,
    );
  }
}

/// Lightweight date/time formatting helpers with no external dependencies.
class GatepassDateFormatter {
  GatepassDateFormatter._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _months[date.month - 1];
    return '$day $month ${date.year}';
  }

  static String formatTimeOfDay(TimeOfDay time) {
    final hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour12:$minute $period';
  }

  static String formatDateTime(DateTime dateTime) {
    final time = TimeOfDay(hour: dateTime.hour, minute: dateTime.minute);
    return '${formatDate(dateTime)}, ${formatTimeOfDay(time)}';
  }
}
