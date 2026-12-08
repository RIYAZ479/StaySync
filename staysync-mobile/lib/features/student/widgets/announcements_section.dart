import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/announcement.dart';
import '../../../services/announcement_store.dart';
import 'announcement_card.dart';

/// Displays published hostel announcements from [AnnouncementStore] on the
/// Student Dashboard with a "View All" action and live updates.
class AnnouncementsSection extends StatelessWidget {
  const AnnouncementsSection({
    super.key,
    this.store,
    this.onViewAll,
    this.onAnnouncementTap,
    this.maxPreviewCount = 3,
  });

  final AnnouncementStore? store;
  final VoidCallback? onViewAll;
  final ValueChanged<Announcement>? onAnnouncementTap;
  final int maxPreviewCount;

  @override
  Widget build(BuildContext context) {
    final activeStore = store ?? AnnouncementStore.instance;

    return ListenableBuilder(
      listenable: activeStore,
      builder: (context, _) {
        final published = activeStore.publishedAnnouncements;
        final previewItems = published.take(maxPreviewCount).toList();
        final hasSampleData = previewItems.any((item) => item.isSampleData);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Hostel Announcements',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor,
                    ),
                  ),
                ),
                if (hasSampleData) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Sample Data',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                if (onViewAll != null)
                  TextButton(
                    onPressed: onViewAll,
                    child: const Text('View All'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (previewItems.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      size: 32,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'No published announcements yet.',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textColor,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (int i = 0; i < previewItems.length; i++) ...[
                AnnouncementCard(
                  announcement: previewItems[i],
                  maxMessageLines: 2,
                  onTap: onAnnouncementTap == null
                      ? null
                      : () => onAnnouncementTap!(previewItems[i]),
                ),
                if (i < previewItems.length - 1) const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }
}
