import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';
import '../../../services/announcement_store.dart';
import '../../../services/complaint_store.dart';
import '../../../services/gatepass_store.dart';
import '../../auth/screens/login_screen.dart';
import '../widgets/warden_summary_cards.dart';
import '../widgets/warden_tools_grid.dart';
import 'warden_complaints_screen.dart';
import 'warden_gatepass_approvals_screen.dart';
import 'warden_notices_screen.dart';

/// Main dashboard for hostel wardens displaying gatepass counts and tools.
class WardenDashboard extends StatefulWidget {
  const WardenDashboard({
    super.key,
    this.store,
    this.complaintStore,
    this.announcementStore,
    this.wardenId,
  });

  final GatepassStore? store;
  final ComplaintStore? complaintStore;
  final AnnouncementStore? announcementStore;
  final String? wardenId;

  @override
  State<WardenDashboard> createState() => _WardenDashboardState();
}

class _WardenDashboardState extends State<WardenDashboard> {
  GatepassStore get _store => widget.store ?? GatepassStore.instance;
  ComplaintStore get _complaintStore =>
      widget.complaintStore ?? ComplaintStore.instance;
  AnnouncementStore get _announcementStore =>
      widget.announcementStore ?? AnnouncementStore.instance;

  int get _pendingCount => _store.requests
      .where((request) => request.status == GatepassStatus.pending)
      .length;

  void _showComingSoon(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openGatepassApprovals() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WardenGatepassApprovalsScreen(store: _store),
      ),
    );
  }

  void _openComplaints() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WardenComplaintsScreen(
          store: _complaintStore,
          wardenId: widget.wardenId,
        ),
      ),
    );
  }

  void _openNotices() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WardenNoticesScreen(
          store: _announcementStore,
          wardenId: widget.wardenId,
        ),
      ),
    );
  }

  void _handleToolTap(WardenToolItem tool) {
    switch (tool.title) {
      case 'Gatepass Approvals':
        _openGatepassApprovals();
      case 'Complaints':
        _openComplaints();
      case 'Post Notice':
        _openNotices();
      default:
        _showComingSoon(tool.comingSoonMessage);
    }
  }

  void _signOut() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.apartment_rounded, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text('StaySync', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () =>
                _showComingSoon('Notifications feature coming soon!'),
            icon: const Icon(Icons.notifications_outlined),
          ),
          TextButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Sign Out'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hello, Warden!',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Manage hostel operations and resident requests.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                  ),
                  const SizedBox(height: 20),
                  ListenableBuilder(
                    listenable: _store,
                    builder: (context, _) {
                      final pendingCount = _pendingCount;
                      final totalCount = _store.requests.length;
                      return Column(
                        children: [
                          WardenOverviewBanner(
                            pendingCount: pendingCount,
                            pendingExtensionCount:
                                _store.pendingExtensions.length,
                          ),
                          const SizedBox(height: 16),
                          WardenSummaryCards(
                            pendingCount: pendingCount,
                            totalCount: totalCount,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Warden Tools',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  WardenToolsGrid(onToolTap: _handleToolTap),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
