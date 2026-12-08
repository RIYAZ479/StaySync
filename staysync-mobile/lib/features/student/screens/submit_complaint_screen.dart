import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/complaint.dart';
import '../../../services/complaint_store.dart';

/// Form screen allowing a student to submit a Private or Group complaint.
class SubmitComplaintScreen extends StatefulWidget {
  const SubmitComplaintScreen({
    super.key,
    this.store,
    this.studentId,
    this.defaultAuthorizedWardenIds = const ['demo-warden-1'],
    this.defaultAllowedMemberIds = const [],
    this.defaultGroupId,
  });

  final ComplaintStore? store;
  final String? studentId;
  final List<String> defaultAuthorizedWardenIds;
  final List<String> defaultAllowedMemberIds;
  final String? defaultGroupId;

  @override
  State<SubmitComplaintScreen> createState() => _SubmitComplaintScreenState();
}

class _SubmitComplaintScreenState extends State<SubmitComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final TextEditingController _groupIdController;

  ComplaintCategory? _selectedCategory;
  ComplaintVisibility _selectedVisibility = ComplaintVisibility.private;
  Complaint? _submittedComplaint;

  ComplaintStore get _store => widget.store ?? ComplaintStore.instance;
  String get _studentId => widget.studentId ?? 'demo-student';

  @override
  void initState() {
    super.initState();
    _groupIdController = TextEditingController(
      text: widget.defaultGroupId ?? '',
    );
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _groupIdController.dispose();
    super.dispose();
  }

  void _submitComplaint() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final created = _store.submitComplaint(
      subject: _subjectController.text,
      description: _descriptionController.text,
      category: _selectedCategory!,
      visibility: _selectedVisibility,
      submitterId: _studentId,
      groupId: _selectedVisibility == ComplaintVisibility.group
          ? _groupIdController.text
          : null,
      allowedMemberIds: _selectedVisibility == ComplaintVisibility.group
          ? widget.defaultAllowedMemberIds
          : const [],
      authorizedWardenIds: widget.defaultAuthorizedWardenIds,
    );

    setState(() {
      _submittedComplaint = created;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit Complaint')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _submittedComplaint != null
                  ? _SubmissionConfirmationCard(
                      complaint: _submittedComplaint!,
                      onDone: () => Navigator.of(context).pop(true),
                    )
                  : Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<ComplaintCategory>(
                            initialValue: _selectedCategory,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            hint: const Text('Select complaint category'),
                            items: ComplaintCategory.values
                                .map(
                                  (category) =>
                                      DropdownMenuItem<ComplaintCategory>(
                                        value: category,
                                        child: Row(
                                          children: [
                                            Icon(
                                              category.icon,
                                              size: 18,
                                              color: AppTheme.primaryColor,
                                            ),
                                            const SizedBox(width: 10),
                                            Text(category.label),
                                          ],
                                        ),
                                      ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedCategory = value;
                              });
                            },
                            validator: (value) => value == null
                                ? 'Please select a complaint category'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _subjectController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Subject',
                              hintText: 'Brief title of the issue',
                              prefixIcon: Icon(Icons.title_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a complaint subject';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _descriptionController,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                              hintText: 'Provide location, room/block, and issue details',
                              prefixIcon: Icon(Icons.notes_outlined),
                              alignLabelWithHint: true,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a complaint description';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Visibility',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppTheme.textColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SegmentedButton<ComplaintVisibility>(
                            segments: ComplaintVisibility.values
                                .map(
                                  (visibility) =>
                                      ButtonSegment<ComplaintVisibility>(
                                        value: visibility,
                                        label: Text(visibility.label),
                                        icon: Icon(visibility.icon),
                                      ),
                                )
                                .toList(),
                            selected: {_selectedVisibility},
                            onSelectionChanged: (selection) {
                              setState(() {
                                _selectedVisibility = selection.first;
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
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
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _selectedVisibility.icon,
                                  color: AppTheme.primaryColor,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _selectedVisibility.description,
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
                          if (_selectedVisibility ==
                              ComplaintVisibility.group) ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _groupIdController,
                              decoration: const InputDecoration(
                                labelText: 'Group ID (optional demo label)',
                                hintText: 'e.g. wing-a',
                                prefixIcon: Icon(Icons.group_work_outlined),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _submitComplaint,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Submit Complaint',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubmissionConfirmationCard extends StatelessWidget {
  const _SubmissionConfirmationCard({
    required this.complaint,
    required this.onDone,
  });

  final Complaint complaint;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: complaint.status.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                complaint.status.icon,
                color: complaint.status.color,
                size: 36,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Complaint Submitted',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your complaint has been recorded for review by an authorized warden.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          _ConfirmRow(label: 'Complaint ID', value: complaint.id),
          _ConfirmRow(label: 'Category', value: complaint.category.label),
          _ConfirmRow(label: 'Subject', value: complaint.subject),
          _ConfirmRow(label: 'Visibility', value: complaint.visibility.label),
          _ConfirmRow(
            label: 'Status',
            value: complaint.status.label,
            valueColor: complaint.status.color,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: onDone,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'View My Complaints',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  const _ConfirmRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppTheme.textColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
