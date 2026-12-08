import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';
import '../../../services/gatepass_store.dart';
import '../widgets/gatepass_request_cards.dart';
import 'approved_gatepass_screen.dart';
import 'gatepass_extension_screen.dart';
import 'gatepass_request_screen.dart';

/// Displays the student's submitted gatepass requests alongside labeled sample data.
class GatepassHistoryScreen extends StatefulWidget {
  const GatepassHistoryScreen({super.key, this.store});

  final GatepassStore? store;

  @override
  State<GatepassHistoryScreen> createState() => _GatepassHistoryScreenState();
}

class _GatepassHistoryScreenState extends State<GatepassHistoryScreen> {
  GatepassStatus? _selectedFilter;

  GatepassStore get _store => widget.store ?? GatepassStore.instance;

  List<GatepassRequest> _filteredRequests(List<GatepassRequest> all) {
    if (_selectedFilter == null) {
      return all;
    }
    return all.where((r) => r.status == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Gatepass History'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GatepassRequestScreen(store: _store),
                ),
              );
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _store,
              builder: (context, _) {
                final items = _filteredRequests(_store.requests);
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                                'Entries marked "Sample Demo" are sample data showing Pending, Approved, and Rejected statuses. Your submitted requests appear at the top.',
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
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('All'),
                              selected: _selectedFilter == null,
                              onSelected: (_) {
                                setState(() {
                                  _selectedFilter = null;
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            for (final status in GatepassStatus.values) ...[
                              ChoiceChip(
                                label: Text(status.filterLabel),
                                selected: _selectedFilter == status,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedFilter = status;
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (items.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.history_toggle_off,
                                size: 40,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No gatepass requests match this filter.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textColor,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (int i = 0; i < items.length; i++) ...[
                          GatepassHistoryCard(
                            request: items[i],
                            onViewApprovedPass:
                                items[i].status == GatepassStatus.approved &&
                                    items[i].passNumber != null
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ApprovedGatepassScreen(
                                          request: items[i],
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            onRequestExtension:
                                items[i].status == GatepassStatus.approved &&
                                    !items[i].isSampleData &&
                                    !items[i].hasPendingExtension
                                ? () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => GatepassExtensionScreen(
                                          store: _store,
                                          requestNumber: items[i].requestNumber,
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                          if (i < items.length - 1) const SizedBox(height: 12),
                        ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
