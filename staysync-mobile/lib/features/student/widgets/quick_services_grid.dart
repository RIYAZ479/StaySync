import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Metadata for a quick service tile on the Student Dashboard.
class QuickServiceItem {
  const QuickServiceItem({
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

/// Default Phase 2 student quick services.
const List<QuickServiceItem> studentQuickServices = [
  QuickServiceItem(
    title: 'Request Gatepass',
    icon: Icons.add_card_outlined,
    accentColor: AppTheme.primaryColor,
    comingSoonMessage:
        'Extended outing gatepass request will be added in the next phase.',
  ),
  QuickServiceItem(
    title: 'Request Time Extension',
    icon: Icons.more_time_outlined,
    accentColor: Color(0xFF0284C7),
    comingSoonMessage:
        'Separate return-time extension requests are coming soon.',
  ),
  QuickServiceItem(
    title: 'Submit Complaint',
    icon: Icons.build_outlined,
    accentColor: Color(0xFFD97706),
    comingSoonMessage: 'Hostel complaint submission is coming soon.',
  ),
  QuickServiceItem(
    title: 'Messages',
    icon: Icons.chat_bubble_outline,
    accentColor: Color(0xFF059669),
    comingSoonMessage: 'Student-warden messaging is coming soon.',
  ),
  QuickServiceItem(
    title: 'My Gatepass History',
    icon: Icons.history,
    accentColor: Color(0xFF7C3AED),
    comingSoonMessage: 'Gatepass history viewer is coming soon.',
  ),
  QuickServiceItem(
    title: 'Warden Availability',
    icon: Icons.event_available_outlined,
    accentColor: Color(0xFF2563EB),
    comingSoonMessage: 'Warden availability schedule is coming soon.',
  ),
];

/// Responsive grid of student quick-service cards.
class QuickServicesGrid extends StatelessWidget {
  const QuickServicesGrid({
    super.key,
    required this.onServiceTap,
    this.services = studentQuickServices,
  });

  final ValueChanged<QuickServiceItem> onServiceTap;
  final List<QuickServiceItem> services;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns = constraints.maxWidth >= 680 ? 3 : 2;
        return GridView.builder(
          itemCount: services.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 136,
          ),
          itemBuilder: (context, index) {
            final item = services[index];
            return _QuickServiceCard(
              item: item,
              onTap: () => onServiceTap(item),
            );
          },
        );
      },
    );
  }
}

class _QuickServiceCard extends StatelessWidget {
  const _QuickServiceCard({required this.item, required this.onTap});

  final QuickServiceItem item;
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
