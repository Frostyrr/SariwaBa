import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../constants/theme/app_typography.dart';
import '../../../../controllers/admin/admin_controller.dart';
import '../../../../models/admin/admin_user_model.dart';
import '../../../../widgets/common/sariwa_toast.dart';
import 'admin_shared_widgets.dart';

/// Tab 1: Registered Inspectors & Role/Suspension Management.
class AdminUsersTab extends StatelessWidget {
  final AdminState state;
  final AdminController controller;
  final dynamic currentUser;
  final TextEditingController searchController;

  const AdminUsersTab({
    super.key,
    required this.state,
    required this.controller,
    required this.currentUser,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    final roleLabel = state.selectedRoleFilter == 'admin'
        ? 'Admins'
        : state.selectedRoleFilter == 'user'
            ? 'Inspectors'
            : 'All Roles';

    final roleDropdown = AdminFilterDropdown(
      value: roleLabel,
      items: const ['All Roles', 'Admins', 'Inspectors'],
      icon: CupertinoIcons.person_2,
      onChanged: (val) {
        if (val == 'All Roles') {
          controller.filterUsersByRole(null);
        } else if (val == 'Admins') {
          controller.filterUsersByRole('admin');
        } else {
          controller.filterUsersByRole('user');
        }
      },
    );

    final searchField = TextField(
      controller: searchController,
      textAlignVertical: TextAlignVertical.center,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: Color(0xFF111111),
      ),
      cursorColor: const Color(0xFF111111),
      onChanged: controller.searchUsers,
      decoration: InputDecoration(
        hintText: 'Search by inspector name, email, or username...',
        hintStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: Color(0xFFA1A1AA),
        ),
        suffixIcon: searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(CupertinoIcons.clear_circled, size: 15),
                color: const Color(0xFF71717A),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: () {
                  searchController.clear();
                  controller.searchUsers('');
                },
              )
            : null,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 560;
              return Row(
                children: [
                  const Icon(
                    CupertinoIcons.search,
                    size: 16,
                    color: Color(0xFF71717A),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: searchField),
                  const SizedBox(width: 10),
                  if (isNarrow)
                    AdminMoreFiltersButton(
                      hasActiveFilter: state.selectedRoleFilter != null,
                      options: [
                        AdminFilterOption(
                          label: 'All Roles',
                          selected: state.selectedRoleFilter == null,
                          onTap: () => controller.filterUsersByRole(null),
                        ),
                        AdminFilterOption(
                          label: 'Admins',
                          selected: state.selectedRoleFilter == 'admin',
                          onTap: () => controller.filterUsersByRole('admin'),
                        ),
                        AdminFilterOption(
                          label: 'Inspectors',
                          selected: state.selectedRoleFilter == 'user',
                          onTap: () => controller.filterUsersByRole('user'),
                        ),
                      ],
                    )
                  else
                    roleDropdown,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        AdminSurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Registered Inspectors (${state.users.length})',
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const Text(
                      'Protected against self-demotion & self-suspension',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ],
                ),
              ),
              adminHairlineDivider(),
              if (state.users.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'No matching inspectors found.',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 13.5,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.users.length,
                  separatorBuilder: (_, _) => adminHairlineDivider(),
                  itemBuilder: (context, index) {
                    final user = state.users[index];
                    final isSelf = currentUser?.id != null &&
                        user.id.toString() == currentUser.id.toString();
                    return _UserDirectoryRow(
                      user: user,
                      isSelf: isSelf,
                      controller: controller,
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UserDirectoryRow extends StatelessWidget {
  final AdminUserModel user;
  final bool isSelf;
  final AdminController controller;

  const _UserDirectoryRow({
    required this.user,
    required this.isSelf,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: 17,
      backgroundColor: user.isAdmin
          ? const Color(0xFF111111)
          : const Color(0xFFF5F5F7),
      child: Text(
        user.initials,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: user.isAdmin ? Colors.white : const Color(0xFF111111),
        ),
      ),
    );

    final titleRow = Row(
      children: [
        Flexible(
          child: Text(
            user.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111111),
            ),
          ),
        ),
        if (isSelf) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'YOU',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF525252),
              ),
            ),
          ),
        ],
      ],
    );

    final subtitleRow = Text(
      '${user.email} · ${user.scanCount} scans',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 12,
        color: Color(0xFF71717A),
        fontFeatures: [ui.FontFeature.tabularFigures()],
      ),
    );

    final roleBadge = _RolePill(role: user.role);
    final statusBadge = _StatusPill(isSuspended: user.isSuspended);
    final menu = _UserActionMenu(
      user: user,
      isSelf: isSelf,
      controller: controller,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 600;

        if (isCompact) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    avatar,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titleRow,
                          const SizedBox(height: 2),
                          subtitleRow,
                        ],
                      ),
                    ),
                    menu,
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 46),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [roleBadge, statusBadge],
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleRow,
                    const SizedBox(height: 2),
                    subtitleRow,
                  ],
                ),
              ),
              const SizedBox(width: 12),
              roleBadge,
              const SizedBox(width: 8),
              statusBadge,
              const SizedBox(width: 6),
              menu,
            ],
          ),
        );
      },
    );
  }
}

class _RolePill extends StatelessWidget {
  final String role;

  const _RolePill({required this.role});

  @override
  Widget build(BuildContext context) {
    final isAdmin = role.toLowerCase() == 'admin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAdmin ? const Color(0xFFF0FDFA) : const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isAdmin
              ? const Color(0xFF0F766E).withValues(alpha: 0.25)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Text(
        isAdmin ? 'ADMIN' : 'INSPECTOR',
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: isAdmin ? const Color(0xFF0F766E) : const Color(0xFF525252),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool isSuspended;

  const _StatusPill({required this.isSuspended});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSuspended ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isSuspended ? 'SUSPENDED' : 'ACTIVE',
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color:
              isSuspended ? const Color(0xFFDC2626) : const Color(0xFF047857),
        ),
      ),
    );
  }
}

class _UserActionMenu extends StatelessWidget {
  final AdminUserModel user;
  final bool isSelf;
  final AdminController controller;

  const _UserActionMenu({
    required this.user,
    required this.isSelf,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(
        CupertinoIcons.ellipsis_vertical,
        size: 16,
        color: Color(0xFF71717A),
      ),
      tooltip: isSelf ? 'Protected Self Account' : 'Manage Inspector',
      elevation: 10,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
      ),
      offset: const Offset(0, 36),
      onSelected: (action) {
        if (action == 'self_notice') {
          SariwaToast.info(
            context,
            'Your own administrator account is protected against self-demotion and self-suspension.',
          );
          return;
        }
        if (action == 'toggle_role') {
          final newRole = user.isAdmin ? 'user' : 'admin';
          _confirmRoleChange(context, newRole);
        } else if (action == 'toggle_suspension') {
          _confirmSuspensionChange(context, !user.isSuspended);
        }
      },
      itemBuilder: (context) {
        if (isSelf) {
          return [
            const PopupMenuItem(
              value: 'self_notice',
              height: 44,
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.shield_fill,
                    size: 15,
                    color: Color(0xFF0F766E),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Your Account (Admin)',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111111),
                          ),
                        ),
                        Text(
                          'Self-demotion & suspension protected',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11.5,
                            color: Color(0xFF71717A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(height: 1),
            const PopupMenuItem(
              value: 'self_notice',
              height: 36,
              child: Row(
                children: [
                  Icon(CupertinoIcons.lock, size: 14, color: Color(0xFF71717A)),
                  SizedBox(width: 10),
                  Text(
                    'Demote to Inspector',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      color: Color(0xFF71717A),
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'self_notice',
              height: 36,
              child: Row(
                children: [
                  Icon(CupertinoIcons.lock, size: 14, color: Color(0xFF71717A)),
                  SizedBox(width: 10),
                  Text(
                    'Suspend Account',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      color: Color(0xFF71717A),
                    ),
                  ),
                ],
              ),
            ),
          ];
        }

        return [
          PopupMenuItem(
            value: 'toggle_role',
            height: 38,
            child: Row(
              children: [
                Icon(
                  user.isAdmin
                      ? CupertinoIcons.person_badge_minus
                      : CupertinoIcons.shield,
                  size: 15,
                  color: const Color(0xFF111111),
                ),
                const SizedBox(width: 10),
                Text(
                  user.isAdmin ? 'Demote to Inspector' : 'Promote to Admin',
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF111111),
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(height: 1),
          PopupMenuItem(
            value: 'toggle_suspension',
            height: 38,
            child: Row(
              children: [
                Icon(
                  user.isSuspended
                      ? CupertinoIcons.checkmark_circle
                      : CupertinoIcons.slash_circle,
                  size: 15,
                  color: user.isSuspended
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFDC2626),
                ),
                const SizedBox(width: 10),
                Text(
                  user.isSuspended ? 'Reactivate Account' : 'Suspend Account',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: user.isSuspended
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }

  void _confirmRoleChange(BuildContext context, String newRole) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          newRole == 'admin' ? 'Promote to Admin?' : 'Demote to Inspector?',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Are you sure you want to change ${user.displayName}\'s role to $newRole?',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13.5,
            color: Color(0xFF525252),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF111111),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              controller.updateUserRole(user.id, newRole);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _confirmSuspensionChange(BuildContext context, bool suspend) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          suspend ? 'Suspend Account?' : 'Reactivate Account?',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          suspend
              ? 'Suspending ${user.displayName} will immediately revoke their authentication access and block future logins.'
              : 'Reactivating will restore authentication and inspection capabilities for ${user.displayName}.',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13.5,
            color: Color(0xFF525252),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: suspend
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              controller.toggleUserSuspension(user.id, suspend: suspend);
            },
            child: Text(suspend ? 'Suspend' : 'Reactivate'),
          ),
        ],
      ),
    );
  }
}
