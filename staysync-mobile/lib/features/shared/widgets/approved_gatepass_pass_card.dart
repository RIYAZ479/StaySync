import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';

/// Visual pass card rendered inside a [RepaintBoundary] for approved passes only.
///
/// Intentionally contains no QR code; gate verification relies on the unique
/// [GatepassRequest.passNumber] and pass details.
class ApprovedGatepassPassCard extends StatelessWidget {
  const ApprovedGatepassPassCard({super.key, required this.request});

  final GatepassRequest request;

  @override
  Widget build(BuildContext context) {
    final passNumber = request.passNumber;
    if (request.status != GatepassStatus.approved || passNumber == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.primaryColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryColor, Color(0xFF1D4ED8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'StaySync Digital Gatepass',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Extended Outing Authorization',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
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
                    color: const Color(0xFF059669),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    request.extendedReturnAt != null ? 'EXTENDED' : 'APPROVED',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'PASS NUMBER',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        passNumber,
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _PassInfoRow(
                  label: 'Request No.',
                  value: request.requestNumber,
                ),
                _PassInfoRow(label: 'Destination', value: request.destination),
                _PassInfoRow(label: 'Reason', value: request.reason),
                _PassInfoRow(
                  label: 'Departure',
                  value: GatepassDateFormatter.formatDateTime(
                    request.departureAt,
                  ),
                ),
                _PassInfoRow(
                  label: 'Original Return',
                  value: GatepassDateFormatter.formatDateTime(
                    request.expectedReturnAt,
                  ),
                ),
                if (request.extendedReturnAt != null)
                  _PassInfoRow(
                    label: 'Effective Return',
                    value: GatepassDateFormatter.formatDateTime(
                      request.effectiveReturnAt,
                    ),
                    valueColor: const Color(0xFF059669),
                  ),
                if (request.latestExtension != null)
                  _PassInfoRow(
                    label: 'Extension Status',
                    value:
                        '${request.latestExtension!.extensionNumber} • ${request.latestExtension!.status.label}',
                    valueColor: request.latestExtension!.status.color,
                  ),
                if (request.reviewedAt != null)
                  _PassInfoRow(
                    label: 'Approved On',
                    value: GatepassDateFormatter.formatDateTime(
                      request.reviewedAt!,
                    ),
                  ),
                if (request.isSampleData) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Sample Demo Gatepass Record',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFD97706),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const Divider(height: 24),
                Text(
                  'Valid with unique pass number only • No QR code required',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PassInfoRow extends StatelessWidget {
  const _PassInfoRow({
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
            width: 120,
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
