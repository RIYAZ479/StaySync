import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Prominent blue banner summarizing warden portal readiness and pending queue.
class WardenOverviewBanner extends StatelessWidget {
  const WardenOverviewBanner({
    super.key,
    required this.pendingCount,
    this.pendingExtensionCount = 0,
  });

  final int pendingCount;
  final int pendingExtensionCount;

  @override
  Widget build(BuildContext context) {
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
                'Hostel Overview',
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
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pendingExtensionCount > 0
                      ? '$pendingCount Pending • $pendingExtensionCount Ext.'
                      : '$pendingCount Pending',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(
                Icons.admin_panel_settings_outlined,
                color: Colors.white,
                size: 28,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Warden Portal Ready',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Extended outing requests require explicit warden approval. Normal outings (4:30 PM – 6:30 PM) use the physical register.',
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Responsive row of summary metric cards for gatepass request counts.
class WardenSummaryCards extends StatelessWidget {
  const WardenSummaryCards({
    super.key,
    required this.pendingCount,
    required this.totalCount,
  });

  final int pendingCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final pendingCard = _SummaryMetricCard(
          title: 'Pending Gatepasses',
          count: pendingCount,
          icon: Icons.hourglass_top_rounded,
          accentColor: const Color(0xFFD97706),
        );
        final totalCard = _SummaryMetricCard(
          title: 'Total Gatepass Requests',
          count: totalCount,
          icon: Icons.assignment_outlined,
          accentColor: AppTheme.primaryColor,
        );

        if (constraints.maxWidth < 340) {
          return Column(
            children: [pendingCard, const SizedBox(height: 12), totalCard],
          );
        }

        return Row(
          children: [
            Expanded(child: pendingCard),
            const SizedBox(width: 14),
            Expanded(child: totalCard),
          ],
        );
      },
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.accentColor,
  });

  final String title;
  final int count;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
