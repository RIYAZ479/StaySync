import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/announcement.dart';
import '../../../services/announcement_store.dart';

/// Screen enabling authorized wardens to create, edit, and publish notices.
class PostNoticeScreen extends StatefulWidget {
  const PostNoticeScreen({
    super.key,
    this.store,
    this.wardenId,
    this.announcement,
  });

  final AnnouncementStore? store;
  final String? wardenId;
  final Announcement? announcement;

  @override
  State<PostNoticeScreen> createState() => _PostNoticeScreenState();
}

class _PostNoticeScreenState extends State<PostNoticeScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _messageController;
  late AnnouncementCategory _selectedCategory;
  late bool _isImportant;
  String? _errorMessage;

  AnnouncementStore get _store => widget.store ?? AnnouncementStore.instance;
  String get _wardenId => widget.wardenId ?? 'demo-warden-1';
  bool get _isEditing => widget.announcement != null;
  bool get _isEditingPublished =>
      widget.announcement?.status == AnnouncementStatus.published;
  bool get _canPublish => _store.canWardenPublish(_wardenId);
  bool get _canModifyTarget {
    final existing = widget.announcement;
    if (existing == null) {
      return _canPublish;
    }
    return _store.canWardenManageAnnouncement(_wardenId, existing);
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.announcement;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _messageController = TextEditingController(text: existing?.message ?? '');
    _selectedCategory = existing?.category ?? AnnouncementCategory.general;
    _isImportant = existing?.isImportant ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _handleSave({required AnnouncementStatus targetStatus}) {
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    try {
      final existing = widget.announcement;
      late final String successMessage;

      if (existing == null) {
        _store.createAnnouncement(
          title: title,
          message: message,
          category: _selectedCategory,
          authorId: _wardenId,
          wardenId: _wardenId,
          isImportant: _isImportant,
          status: targetStatus,
        );
        successMessage = targetStatus == AnnouncementStatus.published
            ? 'Notice published.'
            : 'Draft saved.';
      } else if (existing.status == AnnouncementStatus.published) {
        _store.updateAnnouncement(
          existing.id,
          wardenId: _wardenId,
          title: title,
          message: message,
          category: _selectedCategory,
          isImportant: _isImportant,
        );
        successMessage = 'Notice updated.';
      } else {
        _store.updateAnnouncement(
          existing.id,
          wardenId: _wardenId,
          title: title,
          message: message,
          category: _selectedCategory,
          isImportant: _isImportant,
        );
        if (targetStatus == AnnouncementStatus.published) {
          _store.publishDraft(existing.id, wardenId: _wardenId);
          successMessage = 'Notice published.';
        } else {
          successMessage = 'Draft updated.';
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(successMessage),
            behavior: SnackBarBehavior.floating,
          ),
        );
      Navigator.of(context).pop(true);
    } on StateError catch (error) {
      setState(() => _errorMessage = error.message);
    } on ArgumentError catch (error) {
      setState(
        () => _errorMessage = error.message?.toString() ?? 'Invalid notice.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.announcement;
    final canPublish = _canPublish;
    final canModify = _canModifyTarget;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Notice' : 'Post Notice'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!canPublish) ...[
                  _buildStatusBanner(
                    icon: Icons.lock_outline,
                    color: Colors.red.shade700,
                    title: 'Publishing Permission Required',
                    message: 'You are not authorized to create, edit, or publish notices.',
                  ),
                  const SizedBox(height: 16),
                ] else if (!canModify && existing != null) ...[
                  _buildStatusBanner(
                    icon: Icons.lock_outline,
                    color: Colors.red.shade700,
                    title: 'Read-Only Notice',
                    message: existing.isSampleData
                        ? 'Sample notices cannot be modified or deleted.'
                        : 'Only the author of this notice can edit or publish it.',
                  ),
                  const SizedBox(height: 16),
                ],
                if (existing != null) ...[
                  _buildStatusBanner(
                    icon: existing.status.icon,
                    color: existing.status.color,
                    title: 'Current Status: ${existing.status.label}',
                    message: _isEditingPublished
                        ? 'Published notices are visible to students. Saving changes keeps this notice published.'
                        : 'Draft notices stay hidden from students until published.',
                  ),
                  const SizedBox(height: 16),
                ],
                if (_errorMessage != null) ...[
                  _buildStatusBanner(
                    icon: Icons.error_outline,
                    color: Colors.red.shade700,
                    title: 'Unable to Save Notice',
                    message: _errorMessage!,
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          key: const Key('notice_title_field'),
                          controller: _titleController,
                          enabled: canModify,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Notice Title',
                            hintText: 'Enter a clear headline for students',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter a notice title.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<AnnouncementCategory>(
                          key: const Key('notice_category_field'),
                          initialValue: _selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          items: AnnouncementCategory.values
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Row(
                                    children: [
                                      Icon(
                                        category.icon,
                                        size: 18,
                                        color: category.color,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(category.label),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: canModify
                              ? (value) {
                                  if (value != null) {
                                    setState(() => _selectedCategory = value);
                                  }
                                }
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('notice_message_field'),
                          controller: _messageController,
                          enabled: canModify,
                          minLines: 4,
                          maxLines: 8,
                          decoration: const InputDecoration(
                            labelText: 'Notice Message',
                            hintText: 'Provide details, timings, or instructions for residents...',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter the notice message.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: AppTheme.backgroundColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: SwitchListTile(
                            key: const Key('notice_important_switch'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            title: const Text(
                              'Mark as Important',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textColor,
                              ),
                            ),
                            subtitle: const Text(
                              'Highlights this notice with an urgent badge for students.',
                            ),
                            value: _isImportant,
                            onChanged: canModify
                                ? (value) =>
                                      setState(() => _isImportant = value)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_isEditingPublished)
                  ElevatedButton.icon(
                    onPressed: canModify
                        ? () => _handleSave(
                            targetStatus: AnnouncementStatus.published,
                          )
                        : null,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: canModify
                              ? () => _handleSave(
                                  targetStatus: AnnouncementStatus.draft,
                                )
                              : null,
                          icon: const Icon(Icons.edit_note_outlined),
                          label: const Text('Save Draft'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: canModify
                              ? () => _handleSave(
                                  targetStatus: AnnouncementStatus.published,
                                )
                              : null,
                          icon: const Icon(Icons.campaign_outlined),
                          label: const Text('Publish Notice'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(color: Colors.grey.shade800, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
