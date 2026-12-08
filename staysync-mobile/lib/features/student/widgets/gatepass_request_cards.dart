import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';

/// Banner explaining StaySync's outing policy before submitting a request.
class OutingPolicyBanner extends StatelessWidget {
  const OutingPolicyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppTheme.primaryColor, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Normal outings (4:30 PM – 6:30 PM) use the physical register. Digital gatepass requests are for extended outings and always require warden approval.',
              style: TextStyle(
                color: AppTheme.textColor,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Confirmation summary shown immediately after a gatepass request is submitted.
class GatepassSubmissionConfirmationCard extends StatelessWidget {
  const GatepassSubmissionConfirmationCard({
    super.key,
    required this.request,
    required this.onViewHistory,
    required this.onBackToDashboard,
  });

  final GatepassRequest request;
  final VoidCallback onViewHistory;
  final VoidCallback onBackToDashboard;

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
                color: GatepassStatus.pending.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                GatepassStatus.pending.icon,
                color: GatepassStatus.pending.color,
                size: 36,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Gatepass Request Submitted',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Your request has been logged for warden review. Approved pass images are generated only after warden approval.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          _DetailRow(label: 'Request Number', value: request.requestNumber),
          _DetailRow(label: 'Destination', value: request.destination),
          _DetailRow(
            label: 'Departure',
            value: GatepassDateFormatter.formatDateTime(request.departureAt),
          ),
          _DetailRow(
            label: 'Original Return',
            value: GatepassDateFormatter.formatDateTime(
              request.expectedReturnAt,
            ),
          ),
          if (request.status == GatepassStatus.approved)
            _DetailRow(
              label: 'Effective Return',
              value: GatepassDateFormatter.formatDateTime(
                request.effectiveReturnAt,
              ),
              valueColor: request.extendedReturnAt != null
                  ? const Color(0xFF059669)
                  : AppTheme.textColor,
            ),
          if (request.latestExtension != null) ...[
            _DetailRow(
              label: 'Extension Status',
              value:
                  '${request.latestExtension!.extensionNumber} • ${request.latestExtension!.status.label}',
              valueColor: request.latestExtension!.status.color,
            ),
            _DetailRow(
              label: 'Requested Return',
              value: GatepassDateFormatter.formatDateTime(
                request.latestExtension!.requestedReturnAt,
              ),
            ),
            if (request.latestExtension!.status == GatepassStatus.rejected &&
                request.latestExtension!.rejectionReason != null)
              _DetailRow(
                label: 'Extension Rejected',
                value: request.latestExtension!.rejectionReason!,
                valueColor: const Color(0xFFDC2626),
              ),
          ],
          _DetailRow(
            label: 'Status',
            value: request.status.label,
            valueColor: request.status.color,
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
            onPressed: onBackToDashboard,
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

/// Reusable card displaying a submitted or sample gatepass request in history.
class GatepassHistoryCard extends StatelessWidget {
  const GatepassHistoryCard({
    super.key,
    required this.request,
    this.onViewApprovedPass,
    this.onRequestExtension,
  });

  final GatepassRequest request;
  final VoidCallback? onViewApprovedPass;
  final VoidCallback? onRequestExtension;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
                      request.requestNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.textColor,
                      ),
                    ),
                    if (request.isSampleData)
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
              _StatusChip(status: request.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            request.destination,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            request.reason,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Departure',
            value: GatepassDateFormatter.formatDateTime(request.departureAt),
          ),
          _DetailRow(
            label: 'Original Return',
            value: GatepassDateFormatter.formatDateTime(
              request.expectedReturnAt,
            ),
          ),
          if (request.status == GatepassStatus.approved)
            _DetailRow(
              label: 'Effective Return',
              value: GatepassDateFormatter.formatDateTime(
                request.effectiveReturnAt,
              ),
              valueColor: request.extendedReturnAt != null
                  ? const Color(0xFF059669)
                  : AppTheme.textColor,
            ),
          if (request.latestExtension != null) ...[
            _DetailRow(
              label: 'Extension Status',
              value:
                  '${request.latestExtension!.extensionNumber} • ${request.latestExtension!.status.label}',
              valueColor: request.latestExtension!.status.color,
            ),
            _DetailRow(
              label: 'Requested Return',
              value: GatepassDateFormatter.formatDateTime(
                request.latestExtension!.requestedReturnAt,
              ),
            ),
            if (request.latestExtension!.status == GatepassStatus.rejected &&
                request.latestExtension!.rejectionReason != null)
              _DetailRow(
                label: 'Extension Rejected',
                value: request.latestExtension!.rejectionReason!,
                valueColor: const Color(0xFFDC2626),
              ),
          ],
          if (request.status == GatepassStatus.approved &&
              request.passNumber != null)
            _DetailRow(
              label: 'Pass Number',
              value: request.passNumber!,
              valueColor: AppTheme.primaryColor,
            ),
          if (request.status == GatepassStatus.rejected &&
              request.remarks != null &&
              request.remarks!.isNotEmpty)
            _DetailRow(
              label: 'Rejection Reason',
              value: request.remarks!,
              valueColor: const Color(0xFFDC2626),
            )
          else if (request.remarks != null && request.remarks!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.remarks!,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (request.status == GatepassStatus.approved &&
              request.passNumber != null &&
              onViewApprovedPass != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onViewApprovedPass,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: const Text('View Pass Image'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
          if (request.status == GatepassStatus.approved &&
              request.passNumber != null &&
              !request.isSampleData &&
              !request.hasPendingExtension &&
              onRequestExtension != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onRequestExtension,
                icon: const Icon(Icons.more_time_outlined, size: 18),
                label: const Text('Request Time Extension'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final GatepassStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 14, color: status.color),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: status.color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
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
            width: 124,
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
