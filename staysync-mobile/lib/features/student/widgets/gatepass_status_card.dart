import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';

/// Prominent dashboard card showing the student's current gatepass status.
///
/// Sample demo requests (`isSampleData == true`) are ignored when determining
/// active gatepass status.
class GatepassStatusCard extends StatelessWidget {
  const GatepassStatusCard({
    super.key,
    required this.onRequestExtendedOuting,
    this.latestSessionRequest,
    this.onViewApprovedPass,
    this.onRequestTimeExtension,
  });

  final VoidCallback onRequestExtendedOuting;
  final GatepassRequest? latestSessionRequest;
  final VoidCallback? onViewApprovedPass;
  final VoidCallback? onRequestTimeExtension;

  @override
  Widget build(BuildContext context) {
    final GatepassRequest? request =
        (latestSessionRequest != null && !latestSessionRequest!.isSampleData)
        ? latestSessionRequest
        : null;

    final bool hasActiveApprovedPass =
        request != null &&
        request.status == GatepassStatus.approved &&
        request.passNumber != null;

    final GatepassExtension? latestExtension = request?.latestExtension;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Gatepass Status',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: hasActiveApprovedPass
                      ? const Color(0xFF059669)
                      : Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, size: 8, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      hasActiveApprovedPass ? 'Approved' : 'Inactive',
                      style: const TextStyle(
                        color: Colors.white,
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
          Row(
            children: [
              Icon(
                hasActiveApprovedPass
                    ? Icons.check_circle_outline
                    : Icons.verified_user_outlined,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasActiveApprovedPass
                      ? 'Active Gatepass'
                      : 'No Active Gatepass',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasActiveApprovedPass) ...[
            Text(
              'Pass ${request.passNumber} • ${request.destination}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Effective return: ${GatepassDateFormatter.formatDateTime(request.effectiveReturnAt)}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            if (request.extendedReturnAt != null) ...[
              const SizedBox(height: 2),
              Text(
                'Original return: ${GatepassDateFormatter.formatDateTime(request.expectedReturnAt)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
            if (latestExtension != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Extension ${latestExtension.extensionNumber} • ${latestExtension.status.label}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Requested return: ${GatepassDateFormatter.formatDateTime(latestExtension.requestedReturnAt)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    if (latestExtension.status == GatepassStatus.rejected &&
                        latestExtension.rejectionReason != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Reason: ${latestExtension.rejectionReason!}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ] else ...[
            const Text(
              'Normal outing (4:30 PM – 6:30 PM) uses the physical register. Request a digital gatepass only for extended outings.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (request != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latest Request: ${request.requestNumber} • ${request.status.label}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (request.status == GatepassStatus.rejected &&
                        request.remarks != null &&
                        request.remarks!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Reason: ${request.remarks!}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: hasActiveApprovedPass
                  ? (onViewApprovedPass ?? onRequestExtendedOuting)
                  : onRequestExtendedOuting,
              icon: Icon(
                hasActiveApprovedPass
                    ? Icons.image_outlined
                    : Icons.add_card_outlined,
                size: 20,
              ),
              label: Text(
                hasActiveApprovedPass
                    ? 'View Approved Pass'
                    : 'Request Extended Gatepass',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primaryColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (hasActiveApprovedPass && onRequestTimeExtension != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onRequestTimeExtension,
                icon: const Icon(Icons.more_time_outlined, size: 18),
                label: const Text(
                  'Request Time Extension',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.7)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
