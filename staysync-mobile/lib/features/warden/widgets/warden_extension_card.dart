import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';

/// Card displaying a return-time extension request and manual Approve/Reject actions.
class WardenExtensionCard extends StatelessWidget {
  const WardenExtensionCard({
    super.key,
    required this.gatepass,
    required this.extension,
    required this.onApprove,
    required this.onReject,
  });

  final GatepassRequest gatepass;
  final GatepassExtension extension;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final isPending = extension.status == GatepassStatus.pending;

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
                      extension.extensionNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.textColor,
                      ),
                    ),
                    if (gatepass.passNumber != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          gatepass.passNumber!,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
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
                  color: extension.status.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      extension.status.icon,
                      size: 14,
                      color: extension.status.color,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      extension.status.label,
                      style: TextStyle(
                        color: extension.status.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${gatepass.destination} (${gatepass.requestNumber})',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 10),
          _DetailRow(
            label: 'Original Deadline',
            value: GatepassDateFormatter.formatDateTime(
              gatepass.expectedReturnAt,
            ),
          ),
          _DetailRow(
            label: 'Current Effective',
            value: GatepassDateFormatter.formatDateTime(
              gatepass.effectiveReturnAt,
            ),
          ),
          _DetailRow(
            label: 'Requested Deadline',
            value: GatepassDateFormatter.formatDateTime(
              extension.requestedReturnAt,
            ),
            valueColor: AppTheme.primaryColor,
          ),
          _DetailRow(label: 'Extension Reason', value: extension.reason),
          if (extension.status == GatepassStatus.rejected &&
              extension.rejectionReason != null &&
              extension.rejectionReason!.isNotEmpty)
            _DetailRow(
              label: 'Rejection Reason',
              value: extension.rejectionReason!,
              valueColor: const Color(0xFFDC2626),
            ),
          if (extension.reviewedAt != null)
            _DetailRow(
              label: 'Reviewed On',
              value: GatepassDateFormatter.formatDateTime(
                extension.reviewedAt!,
              ),
            ),
          if (isPending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reject Extension'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFDC2626)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Approve Extension'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 134,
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
