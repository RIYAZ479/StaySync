import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Supported authentication roles in StaySync.
enum UserRole {
  student(
    label: 'Student',
    identifierLabel: 'Email or Student ID',
    identifierHint: 'e.g. student@hostel.edu or STU1024',
    icon: Icons.school_outlined,
  ),
  warden(
    label: 'Warden',
    identifierLabel: 'Email or Warden ID',
    identifierHint: 'e.g. warden@hostel.edu or WRD201',
    icon: Icons.admin_panel_settings_outlined,
  );

  const UserRole({
    required this.label,
    required this.identifierLabel,
    required this.identifierHint,
    required this.icon,
  });

  final String label;
  final String identifierLabel;
  final String identifierHint;
  final IconData icon;
}

/// Segmented control allowing users to choose between Student and Warden login.
class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selectedRole,
    required this.onChanged,
  });

  final UserRole selectedRole;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Login as',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 10),
        SegmentedButton<UserRole>(
          segments: UserRole.values
              .map(
                (role) => ButtonSegment<UserRole>(
                  value: role,
                  label: Text(role.label),
                  icon: Icon(role.icon),
                ),
              )
              .toList(),
          selected: {selectedRole},
          onSelectionChanged: (selection) {
            onChanged(selection.first);
          },
        ),
      ],
    );
  }
}
