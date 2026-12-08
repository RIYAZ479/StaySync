import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/announcement.dart';
import '../../../services/announcement_store.dart';
import '../../student/screens/announcement_detail_screen.dart';
import '../widgets/warden_notice_card.dart';
import 'post_notice_screen.dart';

/// Warden screen for managing hostel announcements (create, publish, edit, delete).
class WardenNoticesScreen extends StatefulWidget {
  const WardenNoticesScreen({super.key, this.store, this.wardenId});

  final AnnouncementStore? store;
  final String? wardenId;

  @override
  State<WardenNoticesScreen> createState() => _WardenNoticesScreenState();
}

class _WardenNoticesScreenState extends State<WardenNoticesScreen> {
  AnnouncementStatus? _selectedStatus;

  AnnouncementStore get _store => widget.store ?? AnnouncementStore.instance;
  String get _wardenId => (widget.wardenId ?? 'demo-warden-1').trim();

  List<Announcement> _visibleForCurrentWarden() {
    final notices = _store.noticesForWarden(wardenId: _wardenId);
    if (_selectedStatus == null) {
      return notices;
    }
    return notices.where((item) => item.status == _selectedStatus).toList();
  }

  void _openCreateNotice() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PostNoticeScreen(store: _store, wardenId: _wardenId),
      ),
    );
  }

  void _openEditNotice(Announcement announcement) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PostNoticeScreen(
          store: _store,
          wardenId: _wardenId,
          announcement: announcement,
        ),
      ),
    );
  }

  void _openDetails(Announcement announcement) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnnouncementDetailScreen(announcement: announcement),
      ),
    );
  }

  void _publishDraft(Announcement announcement) {
    try {
      final published = _store.publishDraft(
        announcement.id,
        wardenId: _wardenId,
      );
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Published "${published.title}"')),
        );
    } on StateError catch (error) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmAndDelete(Announcement announcement) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Notice'),
          content: Text(
            'Are you sure you want to delete "${announcement.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    try {
      _store.deleteAnnouncement(announcement.id, wardenId: _wardenId);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${announcement.title}"')),
        );
    } on StateError catch (error) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hostel Notices'),
        actions: [
          if (_store.canWardenPublish(_wardenId))
            TextButton.icon(
              onPressed: _openCreateNotice,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final canPublish = _store.canWardenPublish(_wardenId);
                if (!canPublish) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _UnauthorizedPublisherCard(wardenId: _wardenId),
                  );
                }

                final items = _visibleForCurrentWarden();

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Authorized publisher: $_wardenId. Only Published notices appear on the Student Dashboard.',
                                style: const TextStyle(
                                  color: AppTheme.textColor,
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _openCreateNotice,
                          icon: const Icon(Icons.campaign_outlined),
                          label: const Text(
                            'Create Notice',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _selectedStatus == null,
                              onSelected: (_) {
                                setState(() {
                                  _selectedStatus = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            for (final status in AnnouncementStatus.values) ...[
                              ChoiceChip(
                                label: Text(status.label),
                                selected: _selectedStatus == status,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedStatus = status;
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (items.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.campaign_outlined,
                                size: 42,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _selectedStatus == null
                                    ? 'No announcements yet.'
                                    : 'No ${_selectedStatus!.label.toLowerCase()} announcements found.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textColor,
                                ),
                              ),
                              if (_selectedStatus != null) ...[
                                const SizedBox(height: 10),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedStatus = null;
                                    });
                                  },
                                  child: const Text('Show All'),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        for (int i = 0; i < items.length; i++) ...[
                          WardenNoticeCard(
                            announcement: items[i],
                            onTap: () => _openDetails(items[i]),
                            onEdit:
                                _store.canWardenManageAnnouncement(
                                  _wardenId,
                                  items[i],
                                )
                                ? () => _openEditNotice(items[i])
                                : null,
                            onDelete:
                                _store.canWardenManageAnnouncement(
                                  _wardenId,
                                  items[i],
                                )
                                ? () => _confirmAndDelete(items[i])
                                : null,
                            onPublish:
                                items[i].status == AnnouncementStatus.draft &&
                                    _store.canWardenManageAnnouncement(
                                      _wardenId,
                                      items[i],
                                    )
                                ? () => _publishDraft(items[i])
                                : null,
                          ),
                          if (i < items.length - 1) const SizedBox(height: 12),
                        ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _UnauthorizedPublisherCard extends StatelessWidget {
  const _UnauthorizedPublisherCard({required this.wardenId});

  final String wardenId;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          const Icon(Icons.lock_outline, size: 44, color: Color(0xFFDC2626)),
          const SizedBox(height: 12),
          const Text(
            'Publishing Permission Required',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Warden "${wardenId.isEmpty ? 'unknown' : wardenId}" is not authorized to view drafts, publish, edit, or delete announcements.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
        ],
      ),
    );
  }
}
