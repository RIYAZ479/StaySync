import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';
import '../../../services/gatepass_store.dart';
import '../widgets/picker_form_field.dart';
import 'gatepass_history_screen.dart';

/// Screen for submitting a separate return-time extension for an approved gatepass.
class GatepassExtensionScreen extends StatefulWidget {
  const GatepassExtensionScreen({
    super.key,
    this.store,
    this.requestNumber,
    this.initialRequestedDate,
    this.initialRequestedTime,
  });

  final GatepassStore? store;
  final String? requestNumber;
  final DateTime? initialRequestedDate;
  final TimeOfDay? initialRequestedTime;

  @override
  State<GatepassExtensionScreen> createState() =>
      _GatepassExtensionScreenState();
}

class _GatepassExtensionScreenState extends State<GatepassExtensionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  DateTime? _requestedDate;
  TimeOfDay? _requestedTime;
  String? _formErrorMessage;
  GatepassExtension? _submittedExtension;

  GatepassStore get _store => widget.store ?? GatepassStore.instance;

  @override
  void initState() {
    super.initState();
    _requestedDate = widget.initialRequestedDate;
    _requestedTime = widget.initialRequestedTime;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  GatepassRequest? _resolveTargetPass() {
    if (widget.requestNumber != null) {
      return _store.findRequest(widget.requestNumber!);
    }
    return _store.activeApprovedSessionPass;
  }

  Future<void> _pickDate(GatepassRequest target) async {
    final base = target.effectiveReturnAt;
    final initial = _requestedDate ?? base;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(base.year, base.month, base.day),
      lastDate: DateTime(base.year + 1),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _formErrorMessage = null;
      _requestedDate = picked;
    });
  }

  Future<void> _pickTime(GatepassRequest target) async {
    final base = target.effectiveReturnAt;
    final initial =
        _requestedTime ??
        TimeOfDay(hour: (base.hour + 1) % 24, minute: base.minute);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _formErrorMessage = null;
      _requestedTime = picked;
    });
  }

  void _submit(GatepassRequest target) {
    setState(() {
      _formErrorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final requestedReturnAt = DateTime(
      _requestedDate!.year,
      _requestedDate!.month,
      _requestedDate!.day,
      _requestedTime!.hour,
      _requestedTime!.minute,
    );

    if (!requestedReturnAt.isAfter(target.effectiveReturnAt)) {
      setState(() {
        _formErrorMessage = 'Requested return time must be later than the current effective return deadline.';
      });
      return;
    }

    final created = _store.submitExtensionRequest(
      requestNumber: target.requestNumber,
      requestedReturnAt: requestedReturnAt,
      reason: _reasonController.text,
    );

    setState(() {
      _submittedExtension = created;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Time Extension')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final target = _resolveTargetPass();
                final isEligible =
                    target != null &&
                    target.status == GatepassStatus.approved &&
                    target.passNumber != null &&
                    !target.isSampleData;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: !isEligible
                      ? _IneligiblePassCard(
                          onBack: () => Navigator.of(context).pop(),
                        )
                      : _submittedExtension != null
                      ? _ExtensionConfirmationCard(
                          pass: target,
                          extension: _submittedExtension!,
                          onViewHistory: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    GatepassHistoryScreen(store: _store),
                              ),
                            );
                          },
                          onBack: () => Navigator.of(context).pop(),
                        )
                      : target.hasPendingExtension
                      ? _PendingExtensionCard(
                          pass: target,
                          extension: target.extensions.firstWhere(
                            (e) => e.status == GatepassStatus.pending,
                          ),
                          onBack: () => Navigator.of(context).pop(),
                        )
                      : _buildForm(target),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(GatepassRequest target) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Pass ${target.passNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                _SummaryRow(label: 'Destination', value: target.destination),
                _SummaryRow(
                  label: 'Original Return',
                  value: GatepassDateFormatter.formatDateTime(
                    target.expectedReturnAt,
                  ),
                ),
                _SummaryRow(
                  label: 'Current Effective',
                  value: GatepassDateFormatter.formatDateTime(
                    target.effectiveReturnAt,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                    'A pending extension requires warden approval and never changes your original approved return deadline until approved.',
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
          const SizedBox(height: 20),
          const Text(
            'Requested New Return Deadline',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final dateField = PickerFormField<DateTime>(
                labelText: 'New return date',
                value: _requestedDate,
                displayText: _requestedDate == null
                    ? null
                    : GatepassDateFormatter.formatDate(_requestedDate!),
                prefixIcon: Icons.event_outlined,
                onTap: () => _pickDate(target),
                validator: (value) =>
                    value == null ? 'Please select new return date' : null,
              );
              final timeField = PickerFormField<TimeOfDay>(
                labelText: 'New return time',
                value: _requestedTime,
                displayText: _requestedTime == null
                    ? null
                    : GatepassDateFormatter.formatTimeOfDay(_requestedTime!),
                prefixIcon: Icons.schedule_outlined,
                onTap: () => _pickTime(target),
                validator: (value) =>
                    value == null ? 'Please select new return time' : null,
              );
              if (constraints.maxWidth >= 500) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: dateField),
                    const SizedBox(width: 12),
                    Expanded(child: timeField),
                  ],
                );
              }
              return Column(
                children: [dateField, const SizedBox(height: 14), timeField],
              );
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Reason for extension',
              hintText: 'Explain why you need extra time before returning',
              prefixIcon: Icon(Icons.notes_outlined),
              alignLabelWithHint: true,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter the reason for extension';
              }
              return null;
            },
          ),
          if (_formErrorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Color(0xFFDC2626),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _formErrorMessage!,
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: () => _submit(target),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Submit Extension Request',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IneligiblePassCard extends StatelessWidget {
  const _IneligiblePassCard({required this.onBack});

  final VoidCallback onBack;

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.lock_clock_outlined,
            size: 46,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(height: 14),
          const Text(
            'Approved Gatepass Required',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Only an already-approved extended gatepass can request a return-time extension.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: const BorderSide(color: AppTheme.primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Back to Dashboard'),
          ),
        ],
      ),
    );
  }
}

class _PendingExtensionCard extends StatelessWidget {
  const _PendingExtensionCard({
    required this.pass,
    required this.extension,
    required this.onBack,
  });

  final GatepassRequest pass;
  final GatepassExtension extension;
  final VoidCallback onBack;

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
          Icon(
            GatepassStatus.pending.icon,
            size: 42,
            color: GatepassStatus.pending.color,
          ),
          const SizedBox(height: 12),
          const Text(
            'Extension Request Pending',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Only one pending extension is allowed per gatepass at a time. Your current approved deadline remains unchanged.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          _SummaryRow(label: 'Extension No.', value: extension.extensionNumber),
          _SummaryRow(label: 'Pass Number', value: pass.passNumber ?? '-'),
          _SummaryRow(
            label: 'Current Effective',
            value: GatepassDateFormatter.formatDateTime(pass.effectiveReturnAt),
          ),
          _SummaryRow(
            label: 'Requested Return',
            value: GatepassDateFormatter.formatDateTime(
              extension.requestedReturnAt,
            ),
          ),
          _SummaryRow(
            label: 'Status',
            value: extension.status.label,
            valueColor: extension.status.color,
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: const BorderSide(color: AppTheme.primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }
}

class _ExtensionConfirmationCard extends StatelessWidget {
  const _ExtensionConfirmationCard({
    required this.pass,
    required this.extension,
    required this.onViewHistory,
    required this.onBack,
  });

  final GatepassRequest pass;
  final GatepassExtension extension;
  final VoidCallback onViewHistory;
  final VoidCallback onBack;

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
          Icon(
            GatepassStatus.pending.icon,
            size: 42,
            color: GatepassStatus.pending.color,
          ),
          const SizedBox(height: 12),
          const Text(
            'Extension Request Submitted',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Awaiting manual warden review. Your approved return deadline remains unchanged until approved.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          _SummaryRow(label: 'Extension No.', value: extension.extensionNumber),
          _SummaryRow(label: 'Pass Number', value: pass.passNumber ?? '-'),
          _SummaryRow(
            label: 'Current Effective',
            value: GatepassDateFormatter.formatDateTime(pass.effectiveReturnAt),
          ),
          _SummaryRow(
            label: 'Requested Return',
            value: GatepassDateFormatter.formatDateTime(
              extension.requestedReturnAt,
            ),
          ),
          _SummaryRow(
            label: 'Status',
            value: extension.status.label,
            valueColor: extension.status.color,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: onViewHistory,
            icon: const Icon(Icons.history),
            label: const Text('View Gatepass History'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: const BorderSide(color: AppTheme.primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Back to Dashboard'),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
            width: 132,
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
