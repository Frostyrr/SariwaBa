import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../controllers/admin/admin_controller.dart';
import '../../../controllers/auth/auth_controller.dart';
import '../../../widgets/common/sariwa_skeleton.dart';
import '../../../widgets/common/sariwa_toast.dart';
import '../../../widgets/common/smooth_web_scroll.dart';
import 'admin/admin_audits_tab.dart';
import 'admin/admin_health_tab.dart';
import 'admin/admin_security_tab.dart';
import 'admin/admin_shared_widgets.dart';
import 'admin/admin_telemetry_tab.dart';
import 'admin/admin_users_tab.dart';

/// Monochrome Admin Console coordinator ("95% Monochrome + 5% Surgical Teal").
class AdminPageSection extends ConsumerStatefulWidget {
  final bool isDesktop;
  final ScrollController? scrollController;

  const AdminPageSection({
    super.key,
    required this.isDesktop,
    this.scrollController,
  });

  @override
  ConsumerState<AdminPageSection> createState() => _AdminPageSectionState();
}

class _AdminPageSectionState extends ConsumerState<AdminPageSection> {
  final TextEditingController _userSearchCtrl = TextEditingController();
  final TextEditingController _auditSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adminControllerProvider.notifier).loadDashboard();
    });
  }

  @override
  void dispose() {
    _userSearchCtrl.dispose();
    _auditSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminControllerProvider);
    final adminCtrl = ref.read(adminControllerProvider.notifier);
    final currentUser = ref.watch(authControllerProvider).user;

    if (adminState.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        SariwaToast.error(context, adminState.errorMessage!);
        adminCtrl.clearMessages();
      });
    }

    if (adminState.successMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        SariwaToast.success(context, adminState.successMessage!);
        adminCtrl.clearMessages();
      });
    }

    final adminScrollContent = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminHeaderBar(
              state: adminState,
              controller: adminCtrl,
              isDesktop: widget.isDesktop,
            ),
            const SizedBox(height: 16),
            AdminMetricStrip(state: adminState),
            const SizedBox(height: 16),
            AdminTabSwitcher(state: adminState, controller: adminCtrl),
            const SizedBox(height: 16),
            if (adminState.isLoading && adminState.stats == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: AdminOverviewSkeleton(),
              )
            else
              _buildActiveTabContent(adminState, adminCtrl, currentUser),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );

    return SingleChildScrollView(
      controller: widget.scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        widget.isDesktop ? 32 : 16,
        widget.isDesktop ? 28 : 58,
        widget.isDesktop ? 32 : 16,
        widget.isDesktop ? 32 : 104,
      ),
      child: widget.scrollController != null
          ? SmoothWebScrollChild(
              controller: widget.scrollController!,
              child: adminScrollContent,
            )
          : adminScrollContent,
    );
  }

  Widget _buildActiveTabContent(
    AdminState state,
    AdminController ctrl,
    dynamic currentUser,
  ) {
    switch (state.activeTab) {
      case AdminTab.inspectors:
        return AdminUsersTab(
          state: state,
          controller: ctrl,
          currentUser: currentUser,
          searchController: _userSearchCtrl,
        );
      case AdminTab.telemetry:
        return AdminTelemetryTab(state: state);
      case AdminTab.security:
        return AdminSecurityTab(state: state);
      case AdminTab.health:
        return AdminHealthTab(state: state);
      case AdminTab.audits:
        return AdminAuditsTab(
          state: state,
          controller: ctrl,
          searchController: _auditSearchCtrl,
        );
    }
  }
}
