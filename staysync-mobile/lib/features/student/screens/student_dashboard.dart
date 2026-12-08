import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/announcement.dart';
import '../../../models/gatepass_request.dart';
import '../../../services/announcement_store.dart';
import '../../../services/complaint_store.dart';
import '../../../services/gatepass_store.dart';
import '../../auth/screens/login_screen.dart';
import '../widgets/announcements_section.dart';
import '../widgets/gatepass_status_card.dart';
import '../widgets/quick_services_grid.dart';
import '../widgets/student_tabs.dart';
import 'announcement_detail_screen.dart';
import 'approved_gatepass_screen.dart';
import 'gatepass_extension_screen.dart';
import 'gatepass_history_screen.dart';
import 'gatepass_request_screen.dart';
import 'student_announcements_screen.dart';
import 'student_complaints_screen.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({
    super.key,
    this.store,
    this.complaintStore,
    this.announcementStore,
    this.studentId,
  });

  final GatepassStore? store;
  final ComplaintStore? complaintStore;
  final AnnouncementStore? announcementStore;
  final String? studentId;

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;

  GatepassStore get _store => widget.store ?? GatepassStore.instance;
  ComplaintStore get _complaintStore =>
      widget.complaintStore ?? ComplaintStore.instance;
  AnnouncementStore get _announcementStore =>
      widget.announcementStore ?? AnnouncementStore.instance;

  void _showComingSoon(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openGatepassRequest() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GatepassRequestScreen(store: _store),
      ),
    );
  }

  void _openGatepassHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GatepassHistoryScreen(store: _store),
      ),
    );
  }

  void _openApprovedPass(GatepassRequest request) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ApprovedGatepassScreen(request: request),
      ),
    );
  }

  void _openTimeExtension({String? requestNumber}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GatepassExtensionScreen(
          store: _store,
          requestNumber: requestNumber,
        ),
      ),
    );
  }

  void _openComplaints() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentComplaintsScreen(
          store: _complaintStore,
          studentId: widget.studentId,
        ),
      ),
    );
  }

  void _openAnnouncements() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentAnnouncementsScreen(store: _announcementStore),
      ),
    );
  }

  void _openAnnouncementDetail(Announcement announcement) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnnouncementDetailScreen(announcement: announcement),
      ),
    );
  }

  void _handleServiceTap(QuickServiceItem service) {
    switch (service.title) {
      case 'Request Gatepass':
        _openGatepassRequest();
      case 'Request Time Extension':
        _openTimeExtension();
      case 'Submit Complaint':
        _openComplaints();
      case 'My Gatepass History':
        _openGatepassHistory();
      default:
        _showComingSoon(service.comingSoonMessage);
    }
  }

  void _signOut() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  Widget _buildActiveTab() {
    return switch (_selectedIndex) {
      0 => _buildHomeTab(),
      1 => StudentServicesTab(onServiceTap: _handleServiceTap),
      2 => const StudentMessagesTab(),
      3 => StudentProfileTab(onSignOut: _signOut),
      _ => _buildHomeTab(),
    };
  }

  Widget _buildHomeTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hello, Student!',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Welcome to your hostel dashboard.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
        ),
        const SizedBox(height: 20),
        ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final activePass = _store.activeApprovedSessionPass;
            final displayRequest = activePass ?? _store.latestSessionRequest;
            return GatepassStatusCard(
              latestSessionRequest: displayRequest,
              onRequestExtendedOuting: _openGatepassRequest,
              onViewApprovedPass: activePass == null
                  ? null
                  : () => _openApprovedPass(activePass),
              onRequestTimeExtension:
                  (activePass != null && !activePass.hasPendingExtension)
                  ? () => _openTimeExtension(
                      requestNumber: activePass.requestNumber,
                    )
                  : null,
            );
          },
        ),
        const SizedBox(height: 28),
        const Text(
          'Quick Services',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 14),
        QuickServicesGrid(onServiceTap: _handleServiceTap),
        const SizedBox(height: 28),
        AnnouncementsSection(
          store: _announcementStore,
          onViewAll: _openAnnouncements,
          onAnnouncementTap: _openAnnouncementDetail,
        ),
      ],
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
                _showComingSoon('Notifications center coming soon!'),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () {
              setState(() {
                _selectedIndex = 3;
              });
            },
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
              child: const Icon(
                Icons.person_outline,
                size: 20,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildActiveTab(),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.primaryColor.withValues(alpha: 0.14),
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppTheme.primaryColor),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view, color: AppTheme.primaryColor),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble, color: AppTheme.primaryColor),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppTheme.primaryColor),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
