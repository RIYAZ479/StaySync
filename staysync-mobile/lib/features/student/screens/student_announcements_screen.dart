import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/announcement.dart';
import '../../../services/announcement_store.dart';
import '../widgets/announcement_card.dart';
import 'announcement_detail_screen.dart';

/// Full list of published hostel announcements with category and important filters.
class StudentAnnouncementsScreen extends StatefulWidget {
  const StudentAnnouncementsScreen({super.key, this.store});

  final AnnouncementStore? store;

  @override
  State<StudentAnnouncementsScreen> createState() =>
      _StudentAnnouncementsScreenState();
}

class _StudentAnnouncementsScreenState
    extends State<StudentAnnouncementsScreen> {
  AnnouncementCategory? _selectedCategory;
  bool _importantOnly = false;

  AnnouncementStore get _store => widget.store ?? AnnouncementStore.instance;

  List<Announcement> _applyFilters(List<Announcement> published) {
    return published.where((item) {
      if (_importantOnly && !item.isImportant) {
        return false;
      }
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();
  }

  void _openDetail(Announcement announcement) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnnouncementDetailScreen(announcement: announcement),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hostel Announcements')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final published = _store.publishedAnnouncements;
                final items = _applyFilters(published);
                final hasActiveFilter =
                    _importantOnly || _selectedCategory != null;
                final hasSampleItems = items.any((a) => a.isSampleData);

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasSampleItems) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.primaryColor.withValues(
                                alpha: 0.2,
                              ),
                            ),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: AppTheme.primaryColor,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Entries marked "Sample Demo" are sample notices for frontend demonstration.',
                                  style: TextStyle(
                                    color: AppTheme.textColor,
                                    fontSize: 13,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilterChip(
                            label: const Text('Important Only'),
                            avatar: Icon(
                              Icons.priority_high_rounded,
                              size: 16,
                              color: _importantOnly
                                  ? Colors.white
                                  : const Color(0xFFDC2626),
                            ),
                            selected: _importantOnly,
                            onSelected: (selected) {
                              setState(() {
                                _importantOnly = selected;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _selectedCategory == null,
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategory = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            for (final category
                                in AnnouncementCategory.values) ...[
                              ChoiceChip(
                                label: Text(category.label),
                                selected: _selectedCategory == category,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedCategory = category;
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
                                hasActiveFilter
                                    ? 'No announcements match the selected filters.'
                                    : 'No published announcements yet.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textColor,
                                ),
                              ),
                              if (hasActiveFilter) ...[
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _importantOnly = false;
                                      _selectedCategory = null;
                                    });
                                  },
                                  child: const Text('Clear Filters'),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        for (int i = 0; i < items.length; i++) ...[
                          AnnouncementCard(
                            announcement: items[i],
                            onTap: () => _openDetail(items[i]),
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
