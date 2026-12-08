import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/complaint.dart';
import '../../../services/complaint_store.dart';
import '../widgets/complaint_card.dart';
import 'submit_complaint_screen.dart';

/// Displays complaints visible to the current student and opens submission form.
class StudentComplaintsScreen extends StatefulWidget {
  const StudentComplaintsScreen({
    super.key,
    this.store,
    this.studentId,
    this.memberGroupIds = const {},
    this.defaultAuthorizedWardenIds = const ['demo-warden-1'],
  });

  final ComplaintStore? store;
  final String? studentId;
  final Set<String> memberGroupIds;
  final List<String> defaultAuthorizedWardenIds;

  @override
  State<StudentComplaintsScreen> createState() =>
      _StudentComplaintsScreenState();
}

class _StudentComplaintsScreenState extends State<StudentComplaintsScreen> {
  ComplaintStatus? _selectedStatus;

  ComplaintStore get _store => widget.store ?? ComplaintStore.instance;
  String get _studentId => widget.studentId ?? 'demo-student';

  List<Complaint> _filtered(List<Complaint> visible) {
    if (_selectedStatus == null) {
      return visible;
    }
    return visible.where((c) => c.status == _selectedStatus).toList();
  }

  void _openSubmitComplaint() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubmitComplaintScreen(
          store: _store,
          studentId: _studentId,
          defaultAuthorizedWardenIds: widget.defaultAuthorizedWardenIds,
          defaultGroupId: widget.memberGroupIds.isEmpty
              ? null
              : widget.memberGroupIds.first,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Complaints'),
        actions: [
          TextButton.icon(
            onPressed: _openSubmitComplaint,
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
                final visibleComplaints = _store.complaintsForStudent(
                  studentId: _studentId,
                  memberGroupIds: widget.memberGroupIds,
                );
                final items = _filtered(visibleComplaints);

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
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Private complaints are visible only to you and authorized wardens. Entries marked "Sample Demo" demonstrate sample complaint statuses.',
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
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _openSubmitComplaint,
                          icon: const Icon(Icons.add_comment_outlined),
                          label: const Text(
                            'Submit New Complaint',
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
                              const Text(
                                'No complaints found for this view.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textColor,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (int i = 0; i < items.length; i++) ...[
                          ComplaintCard(complaint: items[i]),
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
