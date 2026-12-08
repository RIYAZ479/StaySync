import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Metadata for a tool card on the Warden Dashboard.
class WardenToolItem {
  const WardenToolItem({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.comingSoonMessage,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final String comingSoonMessage;
}

/// Default Phase 4 Step 2 warden dashboard tools.
const List<WardenToolItem> wardenDashboardTools = [
  WardenToolItem(
    title: 'Gatepass Approvals',
    icon: Icons.fact_check_outlined,
    accentColor: AppTheme.primaryColor,
    comingSoonMessage: 'Gatepass approval actions are coming soon.',
  ),
  WardenToolItem(
    title: 'Complaints',
    icon: Icons.report_problem_outlined,
    accentColor: Color(0xFFD97706),
    comingSoonMessage: 'Student complaints management is coming soon!',
  ),
  WardenToolItem(
    title: 'Post Notice',
    icon: Icons.campaign_outlined,
    accentColor: Color(0xFF059669),
    comingSoonMessage: 'Hostel notice publishing is coming soon!',
  ),
  WardenToolItem(
    title: 'Residents',
    icon: Icons.groups_outlined,
    accentColor: Color(0xFF7C3AED),
    comingSoonMessage: 'Hostel residents directory is coming soon!',
  ),
];

/// Responsive grid of warden management tool cards.
class WardenToolsGrid extends StatelessWidget {
  const WardenToolsGrid({
    super.key,
    required this.onToolTap,
    this.tools = wardenDashboardTools,
  });

  final ValueChanged<WardenToolItem> onToolTap;
  final List<WardenToolItem> tools;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns = constraints.maxWidth >= 680 ? 4 : 2;
        return GridView.builder(
          itemCount: tools.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 132,
          ),
          itemBuilder: (context, index) {
            final item = tools[index];
            return _WardenToolCard(item: item, onTap: () => onToolTap(item));
          },
        );
      },
    );
  }
}

class _WardenToolCard extends StatelessWidget {
  const _WardenToolCard({required this.item, required this.onTap});

  final WardenToolItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.accentColor, size: 26),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: Text(
                  item.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppTheme.textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
