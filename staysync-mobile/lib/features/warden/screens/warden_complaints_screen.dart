import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/complaint.dart';
import '../../../services/complaint_store.dart';
import '../widgets/warden_complaint_card.dart';
import 'warden_complaint_detail_screen.dart';

/// Displays complaints visible to the currently authorized warden with status
/// and category filters.
class WardenComplaintsScreen extends StatefulWidget {
  const WardenComplaintsScreen({super.key, this.store, this.wardenId});

  final ComplaintStore? store;
  final String? wardenId;

  @override
  State<WardenComplaintsScreen> createState() => _WardenComplaintsScreenState();
}

class _WardenComplaintsScreenState extends State<WardenComplaintsScreen> {
  ComplaintStatus? _selectedStatus;
  ComplaintCategory? _selectedCategory;

  ComplaintStore get _store => widget.store ?? ComplaintStore.instance;
  String get _wardenId => widget.wardenId ?? 'demo-warden-1';

  List<Complaint> _applyFilters(List<Complaint> authorized) {
    return authorized.where((complaint) {
      if (_selectedStatus != null && complaint.status != _selectedStatus) {
        return false;
      }
      if (_selectedCategory != null &&
          complaint.category != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();
  }

  void _openComplaintDetail(Complaint complaint) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WardenComplaintDetailScreen(
          complaintId: complaint.id,
          store: _store,
          wardenId: _wardenId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complaints Management')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final authorized = _store.complaintsForWarden(
                  wardenId: _wardenId,
                );
                final items = _applyFilters(authorized);
                final hasActiveFilter =
                    _selectedStatus != null || _selectedCategory != null;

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
                                'Showing complaints authorized for $_wardenId. Complaints outside your authorization are hidden.',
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
                            for (final status in ComplaintStatus.values) ...[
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
                      const SizedBox(height: 12),
                      DropdownButtonFormField<ComplaintCategory?>(
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Filter by category',
                          prefixIcon: Icon(Icons.filter_list_outlined),
                        ),
                        items: [
                          const DropdownMenuItem<ComplaintCategory?>(
                            value: null,
                            child: Text('All Categories'),
                          ),
                          ...ComplaintCategory.values.map(
                            (category) => DropdownMenuItem<ComplaintCategory?>(
                              value: category,
                              child: Text(category.label),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        },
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
                                Icons.inbox_outlined,
                                size: 40,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                hasActiveFilter
                                    ? 'No complaints match the selected filters.'
                                    : 'No authorized complaints found.',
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
                                      _selectedStatus = null;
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
                          WardenComplaintCard(
                            complaint: items[i],
                            onTap: () => _openComplaintDetail(items[i]),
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
