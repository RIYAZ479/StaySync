import 'package:flutter/material.dart';

/// Categories supported for StaySync hostel announcements.
enum AnnouncementCategory {
  general(
    label: 'General',
    icon: Icons.campaign_outlined,
    color: Color(0xFF2563EB),
  ),
  hostelRules(
    label: 'Hostel Rules',
    icon: Icons.gavel_outlined,
    color: Color(0xFF475569),
  ),
  events(label: 'Events', icon: Icons.event_outlined, color: Color(0xFF7C3AED)),
  maintenance(
    label: 'Maintenance',
    icon: Icons.build_circle_outlined,
    color: Color(0xFFD97706),
  ),
  emergency(
    label: 'Emergency',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFDC2626),
  ),
  other(label: 'Other', icon: Icons.info_outline, color: Color(0xFF0284C7));

  const AnnouncementCategory({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;
}

/// Publication lifecycle status of a hostel announcement.
enum AnnouncementStatus {
  draft(
    label: 'Draft',
    color: Color(0xFF64748B),
    icon: Icons.edit_note_outlined,
  ),
  published(
    label: 'Published',
    color: Color(0xFF059669),
    icon: Icons.public_outlined,
  );

  const AnnouncementStatus({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;
}

/// Immutable hostel announcement record.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.isImportant,
    required this.status,
    required this.authorId,
    required this.authorLabel,
    required this.createdAt,
    this.publishedAt,
    this.updatedAt,
    this.isSampleData = false,
  });

  final String id;
  final String title;
  final String message;
  final AnnouncementCategory category;
  final bool isImportant;
  final AnnouncementStatus status;
  final String authorId;
  final String authorLabel;
  final DateTime createdAt;
  final DateTime? publishedAt;
  final DateTime? updatedAt;

  /// Marks seeded demo notices so they are clearly identified as sample data.
  final bool isSampleData;

  Announcement copyWith({
    String? title,
    String? message,
    AnnouncementCategory? category,
    bool? isImportant,
    AnnouncementStatus? status,
    DateTime? publishedAt,
    DateTime? updatedAt,
  }) {
    return Announcement(
      id: id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      isImportant: isImportant ?? this.isImportant,
      status: status ?? this.status,
      authorId: authorId,
      authorLabel: authorLabel,
      createdAt: createdAt,
      publishedAt: publishedAt ?? this.publishedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSampleData: isSampleData,
    );
  }
}

/// Lightweight date formatting helper for announcements.
class AnnouncementDateFormatter {
  AnnouncementDateFormatter._();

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
