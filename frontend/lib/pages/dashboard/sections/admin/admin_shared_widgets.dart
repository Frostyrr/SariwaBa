import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../constants/theme/app_colors.dart';
import '../../../../constants/theme/app_typography.dart';
import '../../../../controllers/admin/admin_controller.dart';
import '../../../../widgets/common/sariwa_scrollbar.dart';
import '../../../../widgets/common/sariwa_skeleton.dart';

/// Shared monochrome surface container for Admin Console sections.
class AdminSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AdminSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

/// Borderless Admin Console header with live system dot and compact Refresh pill.
class AdminHeaderBar extends StatelessWidget {
  final AdminState state;
  final AdminController controller;
  final bool isDesktop;

  const AdminHeaderBar({
    super.key,
    required this.state,
    required this.controller,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    final isHealthy = state.health?.database.isHealthy ?? true;
    final statusLabel = state.health?.database.isHealthy == true
        ? 'Online'
        : 'Ready';
    final textTheme = Theme.of(context).textTheme;

    final headerInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 4,
          children: [
            Text(
              'Admin',
              style: textTheme.headlineMedium?.copyWith(
                fontFamily: AppTypography.fontFamily,
                fontSize: isDesktop ? 26 : 22,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
                color: const Color(0xFF111111),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F7),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isHealthy
                          ? const Color(0xFF0F766E)
                          : const Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    statusLabel,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF525252),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Users, scan activity, and system status.',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            color: Color(0xFF71717A),
          ),
        ),
      ],
    );

    final refreshButton = OutlinedButton.icon(
      onPressed: state.isLoading ? null : () => controller.loadDashboard(),
      icon: state.isLoading
          ? const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: Color(0xFF111111),
              ),
            )
          : const Icon(
              CupertinoIcons.arrow_clockwise,
              size: 14,
              color: Color(0xFF111111),
            ),
      label: Text(state.isLoading ? 'Syncing' : 'Refresh'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF111111),
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.black.withValues(alpha: 0.10)),
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: headerInfo),
        const SizedBox(width: 12),
        refreshButton,
      ],
    );
  }
}

/// Four crisp white mini-KPI cards (`2x2` on mobile, `4-col` on desktop)
/// matching `KpiMetricsRow` on the History page.
class AdminMetricStrip extends StatelessWidget {
  final AdminState state;

  const AdminMetricStrip({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isLoadingStats = state.isLoading && state.stats == null;
    final totals = state.stats?.totals;
    final dist = state.stats?.distribution;
    final latency = state.stats?.latency;

    final cards = [
      _MiniKpiCard(
        eyebrow: 'USERS',
        value: totals?.totalInspectors.toString() ?? '—',
        subtitle: '${totals?.activeInspectorsToday ?? 0} active today',
        dotColor: const Color(0xFF737373),
        isLoading: isLoadingStats,
        sequenceIndex: 0,
      ),
      _MiniKpiCard(
        eyebrow: 'TOTAL SCANS',
        value: totals?.totalScans.toString() ?? '—',
        subtitle: '${totals?.scansToday ?? 0} today',
        dotColor: const Color(0xFF0F766E),
        isLoading: isLoadingStats,
        sequenceIndex: 1,
      ),
      _MiniKpiCard(
        eyebrow: 'FRESH RATE',
        value: '${dist?.freshnessRate.toStringAsFixed(0) ?? '—'}%',
        subtitle:
            '${dist?.freshCount ?? 0} Fresh · ${dist?.notFreshCount ?? 0} Not Fresh',
        dotColor: const Color(0xFF047857),
        isLoading: isLoadingStats,
        sequenceIndex: 2,
      ),
      _MiniKpiCard(
        eyebrow: 'AVG. SPEED',
        value: '${latency?.averageLatencyMs.toStringAsFixed(0) ?? '—'} ms',
        subtitle: 'Response time',
        dotColor: const Color(0xFF737373),
        isLoading: isLoadingStats,
        sequenceIndex: 3,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        const gap = 12.0;

        if (isWide) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                Expanded(child: cards[i]),
                if (i < cards.length - 1) const SizedBox(width: gap),
              ],
            ],
          );
        }

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: gap),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: gap),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: gap),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MiniKpiCard extends StatelessWidget {
  final String eyebrow;
  final String value;
  final String subtitle;
  final Color dotColor;
  final bool isLoading;
  final int sequenceIndex;

  const _MiniKpiCard({
    required this.eyebrow,
    required this.value,
    required this.subtitle,
    required this.dotColor,
    this.isLoading = false,
    this.sequenceIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x14171717)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.4,
                    color: Color(0xFF737373),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (isLoading) ...[
            SariwaSkeletonBox(
              width: 56,
              height: 24,
              sequenceIndex: sequenceIndex,
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
            const SizedBox(height: 6),
            SariwaSkeletonBox(
              width: 88,
              height: 12,
              sequenceIndex: sequenceIndex + 1,
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
          ] else ...[
            Text(
              value,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.6,
                height: 1.05,
                color: Color(0xFF111111),
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Color(0xFF71717A),
                fontFeatures: [ui.FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Monochrome pill tab switcher for the 5 Admin Console sections.
class AdminTabSwitcher extends StatelessWidget {
  final AdminState state;
  final AdminController controller;

  const AdminTabSwitcher({
    super.key,
    required this.state,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      padding: const EdgeInsets.all(4),
      child: SariwaScrollbar(
        alwaysVisible: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Row(
            children: [
              _TabPill(
                label: 'Users',
                icon: CupertinoIcons.person_2,
                isActive: state.activeTab == AdminTab.inspectors,
                onTap: () => controller.setTab(AdminTab.inspectors),
              ),
              _TabPill(
                label: 'Activity',
                icon: CupertinoIcons.waveform_path_ecg,
                isActive: state.activeTab == AdminTab.telemetry,
                onTap: () => controller.setTab(AdminTab.telemetry),
              ),
              _TabPill(
                label: 'Security',
                icon: CupertinoIcons.shield,
                isActive: state.activeTab == AdminTab.security,
                hasAlert:
                    state.security?.metrics.suspiciousPatternDetected == true,
                onTap: () => controller.setTab(AdminTab.security),
              ),
              _TabPill(
                label: 'System',
                icon: CupertinoIcons.heart,
                isActive: state.activeTab == AdminTab.health,
                onTap: () => controller.setTab(AdminTab.health),
              ),
              _TabPill(
                label: 'Scan Log',
                icon: CupertinoIcons.doc_text_search,
                isActive: state.activeTab == AdminTab.audits,
                onTap: () => controller.setTab(AdminTab.audits),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final bool hasAlert;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.icon,
    required this.isActive,
    this.hasAlert = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isActive
                    ? Colors.black.withValues(alpha: 0.08)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: isActive
                      ? const Color(0xFF111111)
                      : const Color(0xFF71717A),
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13.5,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: isActive
                        ? const Color(0xFF111111)
                        : const Color(0xFF71717A),
                  ),
                ),
                if (hasAlert) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDC2626),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminFilterDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final IconData? icon;

  const AdminFilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Filter options',
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
      ),
      offset: const Offset(0, 38),
      onSelected: onChanged,
      itemBuilder: (context) => items.map((i) {
        final isSelected = i == value;
        return PopupMenuItem<String>(
          value: i,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(
                isSelected ? CupertinoIcons.checkmark_alt : null,
                size: 14,
                color: isSelected
                    ? const Color(0xFF0F766E)
                    : Colors.transparent,
              ),
              const SizedBox(width: 8),
              Text(
                i,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: const Color(0xFF111111),
                ),
              ),
            ],
          ),
        );
      }).toList(),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black.withValues(alpha: 0.10)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: const Color(0xFF71717A)),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF111111),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                CupertinoIcons.chevron_down,
                size: 11,
                color: Color(0xFF71717A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminMetricRow extends StatelessWidget {
  final String label;
  final String value;

  const AdminMetricRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Color(0xFF525252),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111111),
              fontFeatures: [ui.FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

String formatAdminDate(DateTime? dt) {
  if (dt == null) return '—';
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
}

/// Thin hairline divider used across Admin lists and tables.
Widget adminHairlineDivider() => Container(
      height: 1,
      color: Colors.black.withValues(alpha: 0.06),
    );

Color adminAccentTeal() => SariwaColors.brandPrimary;

/// Descriptor for a single filter option inside [AdminMoreFiltersButton].
class AdminFilterOption {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const AdminFilterOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });
}

/// Horizontal 3-dot (`Icons.more_horiz`) filter dropdown matching History's
/// mobile utility button pattern.
class AdminMoreFiltersButton extends StatelessWidget {
  final List<AdminFilterOption> options;
  final bool hasActiveFilter;

  const AdminMoreFiltersButton({
    super.key,
    required this.options,
    this.hasActiveFilter = false,
  });

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(-140, 6),
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(6),
        shadowColor: WidgetStatePropertyAll(
          Colors.black.withValues(alpha: 0.12),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
          ),
        ),
      ),
      menuChildren: [
        for (final opt in options)
          MenuItemButton(
            onPressed: opt.onTap,
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(176, 36)),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 10),
              ),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            leadingIcon: Icon(
              opt.selected ? CupertinoIcons.checkmark_alt : null,
              size: 14,
              color: opt.selected
                  ? const Color(0xFF0F766E)
                  : Colors.transparent,
            ),
            child: Text(
              opt.label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13.5,
                fontWeight: opt.selected ? FontWeight.w600 : FontWeight.w400,
                color: const Color(0xFF111111),
              ),
            ),
          ),
      ],
      builder: (context, controller, _) {
        return Semantics(
          button: true,
          label: 'Filter options',
          child: Tooltip(
            message: 'Filter options',
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: Colors.white,
                  shape: CircleBorder(
                    side: BorderSide(
                      color: Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      if (controller.isOpen) {
                        controller.close();
                      } else {
                        controller.open();
                      }
                    },
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.more_horiz,
                        size: 18,
                        color: Color(0xFF111111),
                      ),
                    ),
                  ),
                ),
                if (hasActiveFilter)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F766E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
