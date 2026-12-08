import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';
import '../../../services/gatepass_store.dart';
import '../../student/screens/approved_gatepass_screen.dart';
import '../widgets/warden_approval_card.dart';
import '../widgets/warden_extension_card.dart';

enum _ApprovalFilter { pending, extensions, all, approved, rejected }

/// Screen allowing a warden to manually review, approve, or reject gatepass
/// requests and separate return-time extension requests.
class WardenGatepassApprovalsScreen extends StatefulWidget {
  const WardenGatepassApprovalsScreen({super.key, this.store});

  final GatepassStore? store;

  @override
  State<WardenGatepassApprovalsScreen> createState() =>
      _WardenGatepassApprovalsScreenState();
}

class _WardenGatepassApprovalsScreenState
    extends State<WardenGatepassApprovalsScreen> {
  _ApprovalFilter _selectedFilter = _ApprovalFilter.pending;

  GatepassStore get _store => widget.store ?? GatepassStore.instance;

  List<GatepassRequest> _filteredRequests(List<GatepassRequest> all) {
    return switch (_selectedFilter) {
      _ApprovalFilter.pending =>
        all.where((r) => r.status == GatepassStatus.pending).toList(),
      _ApprovalFilter.approved =>
        all.where((r) => r.status == GatepassStatus.approved).toList(),
      _ApprovalFilter.rejected =>
        all.where((r) => r.status == GatepassStatus.rejected).toList(),
      _ApprovalFilter.all => all,
      _ApprovalFilter.extensions => const [],
    };
  }

  void _approveRequest(GatepassRequest request) {
    final updated = _store.approveRequest(request.requestNumber);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Approved ${updated.requestNumber} • Pass ${updated.passNumber}',
          ),
        ),
      );
  }

  Future<void> _promptRejectRequest(GatepassRequest request) async {
    final String? reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectReasonDialog(
        title: 'Reject ${request.requestNumber}',
        subtitle:
            'Please provide a reason for rejecting this gatepass request.',
      ),
    );

    if (reason == null || !mounted) {
      return;
    }

    final updated = _store.rejectRequest(request.requestNumber, reason: reason);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Rejected ${updated.requestNumber}')),
      );
  }

  void _approveExtension(GatepassExtension extension) {
    final updated = _store.approveExtension(extension.extensionNumber);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Approved ${updated.extensionNumber} • Return extended',
          ),
        ),
      );
  }

  Future<void> _promptRejectExtension(GatepassExtension extension) async {
    final String? reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectReasonDialog(
        title: 'Reject ${extension.extensionNumber}',
        subtitle: 'Please provide a reason for rejecting this time-extension request.',
      ),
    );

    if (reason == null || !mounted) {
      return;
    }

    final updated = _store.rejectExtension(
      extension.extensionNumber,
      reason: reason,
    );
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Rejected ${updated.extensionNumber}')),
      );
  }

  void _openApprovedPass(GatepassRequest request) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ApprovedGatepassScreen(request: request),
      ),
    );
  }

  List<GatepassExtension> _extensionsForCurrentView() {
    if (_selectedFilter == _ApprovalFilter.extensions) {
      return _store.allExtensions;
    }
    if (_selectedFilter == _ApprovalFilter.pending) {
      return _store.pendingExtensions;
    }
    if (_selectedFilter == _ApprovalFilter.all) {
      return _store.allExtensions;
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gatepass Approvals')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final items = _filteredRequests(_store.requests);
                final extensions = _extensionsForCurrentView();
                final showExtensionsSection =
                    _selectedFilter == _ApprovalFilter.extensions ||
                    extensions.isNotEmpty;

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
                              Icons.info_outline,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Requests and time extensions require manual warden review and are never auto-approved. Student submissions appear above "Sample Demo" entries.',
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
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Pending'),
                              selected:
                                  _selectedFilter == _ApprovalFilter.pending,
                              onSelected: (_) {
                                setState(() {
                                  _selectedFilter = _ApprovalFilter.pending;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(
                                _store.pendingExtensions.isEmpty
                                    ? 'Extensions'
                                    : 'Extensions (${_store.pendingExtensions.length})',
                              ),
                              selected:
                                  _selectedFilter == _ApprovalFilter.extensions,
                              onSelected: (_) {
                                setState(() {
                                  _selectedFilter = _ApprovalFilter.extensions;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _selectedFilter == _ApprovalFilter.all,
                              onSelected: (_) {
                                setState(() {
                                  _selectedFilter = _ApprovalFilter.all;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Approved'),
                              selected:
                                  _selectedFilter == _ApprovalFilter.approved,
                              onSelected: (_) {
                                setState(() {
                                  _selectedFilter = _ApprovalFilter.approved;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Rejected'),
                              selected:
                                  _selectedFilter == _ApprovalFilter.rejected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedFilter = _ApprovalFilter.rejected;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_selectedFilter != _ApprovalFilter.extensions) ...[
                        if (items.isEmpty && !showExtensionsSection)
                          const _EmptyCategoryCard(
                            message: 'No gatepass requests in this category.',
                          )
                        else
                          for (int i = 0; i < items.length; i++) ...[
                            WardenApprovalCard(
                              request: items[i],
                              onApprove: () => _approveRequest(items[i]),
                              onReject: () => _promptRejectRequest(items[i]),
                              onViewPassImage:
                                  items[i].status == GatepassStatus.approved &&
                                      items[i].passNumber != null
                                  ? () => _openApprovedPass(items[i])
                                  : null,
                            ),
                            if (i < items.length - 1)
                              const SizedBox(height: 12),
                          ],
                      ],
                      if (showExtensionsSection) ...[
                        if (_selectedFilter != _ApprovalFilter.extensions &&
                            items.isNotEmpty)
                          const SizedBox(height: 24),
                        const Text(
                          'Return-Time Extension Requests',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (extensions.isEmpty)
                          const _EmptyCategoryCard(
                            message: 'No return-time extension requests yet.',
                          )
                        else
                          for (int i = 0; i < extensions.length; i++) ...[
                            if (_store.findRequest(
                                  extensions[i].requestNumber,
                                ) !=
                                null) ...[
                              WardenExtensionCard(
                                gatepass: _store.findRequest(
                                  extensions[i].requestNumber,
                                )!,
                                extension: extensions[i],
                                onApprove: () =>
                                    _approveExtension(extensions[i]),
                                onReject: () =>
                                    _promptRejectExtension(extensions[i]),
                              ),
                              if (i < extensions.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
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

class _EmptyCategoryCard extends StatelessWidget {
  const _EmptyCategoryCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.fact_check_outlined,
            size: 40,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.subtitle,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Rejection reason',
                    hintText: 'e.g. Guardian confirmation required',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a rejection reason';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_reasonController.text.trim());
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
          ),
          child: const Text('Confirm Reject'),
        ),
      ],
    );
  }
}
