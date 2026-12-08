import 'package:flutter/material.dart';

/// Categories supported for student hostel complaints.
enum ComplaintCategory {
  electricity(label: 'Electricity', icon: Icons.electrical_services_outlined),
  water(label: 'Water', icon: Icons.water_drop_outlined),
  foodQuality(label: 'Food Quality', icon: Icons.restaurant_outlined),
  roomMaintenance(label: 'Room Maintenance', icon: Icons.build_outlined),
  wifiInternet(label: 'Wi-Fi/Internet', icon: Icons.wifi_outlined),
  cleaningSanitation(
    label: 'Cleaning/Sanitation',
    icon: Icons.cleaning_services_outlined,
  ),
  other(label: 'Other', icon: Icons.help_outline);

  const ComplaintCategory({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Visibility scope for a student complaint.
enum ComplaintVisibility {
  private(
    label: 'Private',
    description: 'Visible only to you and wardens explicitly authorized for this complaint.',
    icon: Icons.lock_outline,
  ),
  group(
    label: 'Group',
    description: 'Visible to you, explicitly permitted group members, and authorized wardens.',
    icon: Icons.groups_outlined,
  );

  const ComplaintVisibility({
    required this.label,
    required this.description,
    required this.icon,
  });

  final String label;
  final String description;
  final IconData icon;
}

/// Resolution lifecycle status of a student complaint.
enum ComplaintStatus {
  submitted(
    label: 'Submitted',
    color: Color(0xFF2563EB),
    icon: Icons.mark_email_read_outlined,
  ),
  inProgress(
    label: 'In Progress',
    color: Color(0xFFD97706),
    icon: Icons.pending_actions_outlined,
  ),
  resolved(
    label: 'Resolved',
    color: Color(0xFF059669),
    icon: Icons.check_circle_outline,
  );

  const ComplaintStatus({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;
}

/// Represents a hostel complaint submitted by a student.
class Complaint {
  const Complaint({
    required this.id,
    required this.subject,
    required this.description,
    required this.category,
    required this.visibility,
    required this.submitterId,
    required this.submittedAt,
    required this.status,
    this.groupId,
    this.allowedMemberIds = const [],
    this.authorizedWardenIds = const [],
    this.resolutionNotes,
    this.updatedAt,
    this.resolvedAt,
    this.isSampleData = false,
  });

  final String id;
  final String subject;
  final String description;
  final ComplaintCategory category;
  final ComplaintVisibility visibility;
  final String submitterId;

  /// Optional group identifier for group-scoped complaints.
  final String? groupId;

  /// Explicit student IDs permitted to view a [ComplaintVisibility.group] complaint.
  final List<String> allowedMemberIds;

  /// Explicit warden IDs authorized to view and update this complaint.
  final List<String> authorizedWardenIds;

  final DateTime submittedAt;
  final ComplaintStatus status;
  final String? resolutionNotes;
  final DateTime? updatedAt;
  final DateTime? resolvedAt;

  /// Marks preloaded demo complaints so they are clearly labeled in the UI.
  final bool isSampleData;

  Complaint copyWith({
    ComplaintStatus? status,
    String? resolutionNotes,
    DateTime? updatedAt,
    DateTime? resolvedAt,
  }) {
    return Complaint(
      id: id,
      subject: subject,
      description: description,
      category: category,
      visibility: visibility,
      submitterId: submitterId,
      groupId: groupId,
      allowedMemberIds: allowedMemberIds,
      authorizedWardenIds: authorizedWardenIds,
      submittedAt: submittedAt,
      status: status ?? this.status,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      updatedAt: updatedAt ?? this.updatedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      isSampleData: isSampleData,
    );
  }
}

/// Date formatting helper for complaint timestamps.
class ComplaintDateFormatter {
  ComplaintDateFormatter._();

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

  static String formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = _months[dateTime.month - 1];
    final time = TimeOfDay(hour: dateTime.hour, minute: dateTime.minute);
    final hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$day $month ${dateTime.year}, $hour12:$minute $period';
  }
}
