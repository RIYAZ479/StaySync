import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/complaint.dart';
import '../../../services/complaint_store.dart';

/// Detail and status-update screen for an authorized warden reviewing a complaint.
class WardenComplaintDetailScreen extends StatefulWidget {
  const WardenComplaintDetailScreen({
    super.key,
    required this.complaintId,
    this.store,
    this.wardenId,
  });

  final String complaintId;
  final ComplaintStore? store;
  final String? wardenId;

  @override
  State<WardenComplaintDetailScreen> createState() =>
      _WardenComplaintDetailScreenState();
}

class _WardenComplaintDetailScreenState
    extends State<WardenComplaintDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();

  ComplaintStore get _store => widget.store ?? ComplaintStore.instance;
  String get _wardenId => widget.wardenId ?? 'demo-warden-1';

  @override
  void initState() {
    super.initState();
    final initial = _store.findVisibleToWarden(
      widget.complaintId,
      wardenId: _wardenId,
    );
    if (initial?.resolutionNotes != null) {
      _notesController.text = initial!.resolutionNotes!;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _markInProgress(Complaint complaint) {
    final updated = _store.updateComplaintStatus(
      complaint.id,
      wardenId: _wardenId,
      newStatus: ComplaintStatus.inProgress,
      resolutionNotes: _notesController.text,
    );

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('${updated.id} marked as In Progress')),
      );
  }

  void _resolveComplaint(Complaint complaint) {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final updated = _store.updateComplaintStatus(
      complaint.id,
      wardenId: _wardenId,
      newStatus: ComplaintStatus.resolved,
      resolutionNotes: _notesController.text,
    );

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('${updated.id} marked as Resolved')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Details')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final complaint = _store.findVisibleToWarden(
                  widget.complaintId,
                  wardenId: _wardenId,
                );

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: complaint == null
                      ? const _UnauthorizedComplaintCard()
                      : _buildDetailContent(complaint),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailContent(Complaint complaint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          complaint.id,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.textColor,
                          ),
                        ),
                        if (complaint.isSampleData)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Text(
                              'Sample Demo',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: complaint.status.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          complaint.status.icon,
                          size: 14,
                          color: complaint.status.color,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          complaint.status.label,
                          style: TextStyle(
                            color: complaint.status.color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                complaint.subject,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                complaint.description,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const Divider(height: 28),
              _DetailRow(label: 'Category', value: complaint.category.label),
              _DetailRow(
                label: 'Visibility',
                value: complaint.groupId != null
                    ? '${complaint.visibility.label} (${complaint.groupId})'
                    : complaint.visibility.label,
              ),
              _DetailRow(label: 'Submitted By', value: complaint.submitterId),
              _DetailRow(
                label: 'Submitted On',
                value: ComplaintDateFormatter.formatDateTime(
                  complaint.submittedAt,
                ),
              ),
              if (complaint.updatedAt != null)
                _DetailRow(
                  label: 'Last Updated',
                  value: ComplaintDateFormatter.formatDateTime(
                    complaint.updatedAt!,
                  ),
                ),
              if (complaint.resolvedAt != null)
                _DetailRow(
                  label: 'Resolved On',
                  value: ComplaintDateFormatter.formatDateTime(
                    complaint.resolvedAt!,
                  ),
                  valueColor: const Color(0xFF059669),
                ),
              if (complaint.resolutionNotes != null &&
                  complaint.resolutionNotes!.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Existing Resolution Notes',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        complaint.resolutionNotes!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textColor,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildReviewControls(complaint),
      ],
    );
  }

  Widget _buildReviewControls(Complaint complaint) {
    if (complaint.status == ComplaintStatus.resolved) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF059669).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF059669).withValues(alpha: 0.25),
          ),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: Color(0xFF059669),
              size: 24,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'This complaint has been resolved. No further status changes are permitted.',
                style: TextStyle(
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isSubmitted = complaint.status == ComplaintStatus.submitted;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black12),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isSubmitted ? 'Start Investigation' : 'Complete Resolution',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSubmitted
                  ? 'Move this complaint to In Progress and optionally record initial action notes.'
                  : 'Enter resolution notes before marking this complaint as Resolved.',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: isSubmitted
                    ? 'Progress notes (optional)'
                    : 'Resolution notes',
                hintText: isSubmitted
                    ? 'e.g. Assigned maintenance technician'
                    : 'Describe the action taken to resolve this issue',
                alignLabelWithHint: true,
              ),
              validator: isSubmitted
                  ? null
                  : (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter resolution notes before resolving';
                      }
                      return null;
                    },
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => isSubmitted
                    ? _markInProgress(complaint)
                    : _resolveComplaint(complaint),
                icon: Icon(
                  isSubmitted
                      ? Icons.pending_actions_outlined
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  isSubmitted ? 'Mark In Progress' : 'Resolve Complaint',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSubmitted
                      ? const Color(0xFFD97706)
                      : const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnauthorizedComplaintCard extends StatelessWidget {
  const _UnauthorizedComplaintCard();

  @override
  Widget build(BuildContext context) {
    return Container(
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
            'Unauthorized or Unavailable',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You are not authorized to view or update this complaint.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});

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
            width: 118,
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
