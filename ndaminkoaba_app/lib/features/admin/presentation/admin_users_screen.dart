import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/storage_service.dart';
import '../../../design_system/cards/premium_card.dart';
import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/navigation/admin_shell.dart';
import '../../../design_system/spacing/app_spacing.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/shimmer_list_loader.dart';
import '../../../l10n/app_localizations.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final repository = AdminRepository();
  final searchController = TextEditingController();

  bool isLoading = true;
  List<AdminUser> users = [];
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    StorageService.getUserId().then((id) {
      if (mounted) setState(() => currentUserId = id);
    });
    load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() => isLoading = true);
    try {
      final result = await repository.getUsers(
        search: searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        users = result;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> editUser(AdminUser user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditUserDialog(
        user: user,
        isSelf: user.id == currentUserId,
        repository: repository,
      ),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated.')),
    );
    load();
  }

  Future<void> toggleActive(AdminUser user) async {
    try {
      await repository.setUserActive(user.id, !user.isActive);
      load();
    } on DioException catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(extractErrorMessage(e, fallback: l10n.adminUsersCouldNotUpdateUser))),
      );
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminUsersCouldNotUpdateUser)));
    }
  }

  Future<void> setRole(AdminUser user, String role) async {
    try {
      await repository.setUserRole(user.id, role);
      load();
    } on DioException catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(extractErrorMessage(e, fallback: l10n.adminUsersCouldNotUpdateRole))),
      );
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminUsersCouldNotUpdateRole)));
    }
  }

  Future<void> deleteUser(AdminUser user) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.adminUsersDeleteUserTitle),
          content: Text(l10n.adminUsersDeleteConfirm(user.fullName)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.adminUsersCancel)),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.adminUsersDelete),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    if (!mounted) return;
    try {
      await repository.deleteUser(user.id);
      load();
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(extractErrorMessage(e, fallback: l10n.adminUsersCouldNotDeleteUser))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminShell(
      activeNavKey: 'users',
      title: l10n.adminUsersTitle,
      subtitle: l10n.adminUsersSubtitle(users.length),
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await context.push('/admin/users/new');
            load();
          },
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          icon: const Icon(Icons.person_add, size: 18),
          label: Text(l10n.adminUsersNewUser),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            onSubmitted: (_) => load(),
            decoration: InputDecoration(
              hintText: l10n.adminUsersSearchHint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (isLoading)
            const ShimmerListLoader()
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) => _UserRow(
                user: users[index],
                isSelf: users[index].id == currentUserId,
                onEdit: editUser,
                onToggleActive: toggleActive,
                onSetRole: setRole,
                onDelete: deleteUser,
              ),
            ),
        ],
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.user,
    required this.isSelf,
    required this.onEdit,
    required this.onToggleActive,
    required this.onSetRole,
    required this.onDelete,
  });

  final AdminUser user;
  final bool isSelf;
  final void Function(AdminUser) onEdit;
  final void Function(AdminUser) onToggleActive;
  final void Function(AdminUser, String) onSetRole;
  final void Function(AdminUser) onDelete;

  Color _roleColor() {
    switch (user.role) {
      case 'ADMIN':
        return AppColors.secondary;
      case 'TEACHER':
        return const Color(0xFF3D6BE0);
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = _roleColor();
    final l10n = AppLocalizations.of(context);

    return PremiumCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [roleColor, roleColor.withValues(alpha: 0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.fullName, style: AppTypography.title),
                Text(user.email, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Chip(
                      label: Text(
                        user.role,
                        style: const TextStyle(fontSize: 11),
                      ),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: roleColor.withValues(alpha: 0.15),
                      labelStyle: TextStyle(color: roleColor),
                      side: BorderSide.none,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: user.isActive
                            ? AppColors.success
                            : AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        user.isActive ? l10n.adminUsersActive : l10n.adminUsersDeactivated,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: user.isActive
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                onEdit(user);
              } else if (value == 'toggle') {
                onToggleActive(user);
              } else if (value == 'delete') {
                onDelete(user);
              } else {
                onSetRole(user, value);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit profile')),
              if (!isSelf)
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(user.isActive ? l10n.adminUsersDeactivateAction : l10n.adminUsersActivateAction),
                ),
              if (!isSelf && user.role != 'ADMIN')
                PopupMenuItem(
                  value: 'ADMIN',
                  child: Text(l10n.adminUsersMakeAdminAction),
                ),
              if (!isSelf && user.role != 'TEACHER')
                PopupMenuItem(
                  value: 'TEACHER',
                  child: Text(l10n.adminUsersMakeTeacherAction),
                ),
              if (!isSelf && user.role != 'LEARNER')
                PopupMenuItem(
                  value: 'LEARNER',
                  child: Text(l10n.adminUsersMakeLearnerAction),
                ),
              if (!isSelf)
                PopupMenuItem(
                  value: 'delete',
                  child: Text(l10n.adminUsersDelete, style: TextStyle(color: AppColors.error)),
                ),
              if (isSelf)
                PopupMenuItem(
                  enabled: false,
                  child: Text(l10n.adminUsersThisIsYourAccount),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Form an admin uses to correct a user's profile: name, e-mail, phone and role.
/// Deactivating and deleting stay in the row menu.
class _EditUserDialog extends StatefulWidget {
  const _EditUserDialog({
    required this.user,
    required this.isSelf,
    required this.repository,
  });

  final AdminUser user;
  final bool isSelf;
  final AdminRepository repository;

  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController nameController;
  late final TextEditingController emailController;
  late final TextEditingController phoneController;
  late String role;
  bool isSaving = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.user.fullName);
    emailController = TextEditingController(text: widget.user.email);
    phoneController = TextEditingController(text: widget.user.phone);
    role = widget.user.role;
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() {
      isSaving = true;
      errorMessage = null;
    });
    try {
      await widget.repository.updateUser(
        widget.user.id,
        fullName: nameController.text.trim(),
        email: emailController.text.trim(),
        phone: phoneController.text.trim(),
        role: role,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        isSaving = false;
        errorMessage = extractErrorMessage(e, fallback: 'Could not save the profile. Please try again.');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isSaving = false;
        errorMessage = 'Could not save the profile. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit profile'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'E-mail'),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                        ? null
                        : 'Enter a valid e-mail address';
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone (optional)'),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: InputDecoration(
                    labelText: 'Role',
                    helperText: widget.isSelf ? 'You cannot change your own role.' : null,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'LEARNER', child: Text('Learner')),
                    DropdownMenuItem(value: 'TEACHER', child: Text('Teacher')),
                    DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
                  ],
                  onChanged: widget.isSelf ? null : (v) => setState(() => role = v ?? role),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(errorMessage!, style: TextStyle(color: AppColors.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: isSaving ? null : save,
          child: isSaving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ],
    );
  }
}
