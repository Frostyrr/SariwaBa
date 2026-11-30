import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../constants/theme/app_typography.dart';
import '../../../../controllers/admin/admin_controller.dart';
import '../../../../models/admin/admin_audit_model.dart';
import 'admin_shared_widgets.dart';

/// Tab 5: Strictly Append-Only Global Inspection Scan Log.
class AdminAuditsTab extends StatelessWidget {
  final AdminState state;
  final AdminController controller;
  final TextEditingController searchController;

  const AdminAuditsTab({
    super.key,
    required this.state,
    required this.controller,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    final regionValue = state.auditRegionFilter != null
        ? (state.auditRegionFilter == 'eye'
            ? 'Eye'
            : state.auditRegionFilter == 'gill'
                ? 'Gill'
                : state.auditRegionFilter!)
        : 'All Regions';

    final regionDropdown = AdminFilterDropdown(
      value: regionValue,
      items: const ['All Regions', 'Eye', 'Gill'],
      onChanged: (val) {
        if (val == 'All Regions') {
          controller.filterAudits(region: null);
        } else {
          controller.filterAudits(region: val?.toLowerCase());
        }
      },
    );

    final resultDropdown = AdminFilterDropdown(
      value: state.auditLabelFilter ?? 'All Results',
      items: const ['All Results', 'Fresh', 'Not Fresh'],
      onChanged: (val) {
        if (val == 'All Results') {
          controller.filterAudits(label: null);
        } else {
          controller.filterAudits(label: val);
        }
      },
    );

    final searchField = TextField(
      controller: searchController,
      textAlignVertical: TextAlignVertical.center,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 13.5,
        color: Color(0xFF111111),
      ),
      cursorColor: const Color(0xFF111111),
      onChanged: (val) => controller.filterAudits(search: val),
      decoration: InputDecoration(
        hintText: 'Search audits by inspector email or name...',
        hintStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 13.5,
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
                  controller.filterAudits(search: '');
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
              final isNarrow = constraints.maxWidth < 600;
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
                      hasActiveFilter: state.auditRegionFilter != null ||
                          state.auditLabelFilter != null,
                      options: [
                        AdminFilterOption(
                          label: 'All Regions',
                          selected: state.auditRegionFilter == null,
                          onTap: () => controller.filterAudits(region: null),
                        ),
                        AdminFilterOption(
                          label: 'Eye Only',
                          selected: state.auditRegionFilter == 'eye',
                          onTap: () => controller.filterAudits(region: 'eye'),
                        ),
                        AdminFilterOption(
                          label: 'Gill Only',
                          selected: state.auditRegionFilter == 'gill',
                          onTap: () => controller.filterAudits(region: 'gill'),
                        ),
                        AdminFilterOption(
                          label: 'All Results',
                          selected: state.auditLabelFilter == null,
                          onTap: () => controller.filterAudits(label: null),
                        ),
                        AdminFilterOption(
                          label: 'Fresh Only',
                          selected: state.auditLabelFilter == 'Fresh',
                          onTap: () => controller.filterAudits(label: 'Fresh'),
                        ),
                        AdminFilterOption(
                          label: 'Not Fresh Only',
                          selected: state.auditLabelFilter == 'Not Fresh',
                          onTap: () =>
                              controller.filterAudits(label: 'Not Fresh'),
                        ),
                      ],
                    )
                  else ...[
                    regionDropdown,
                    const SizedBox(width: 8),
                    resultDropdown,
                  ],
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
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Global Inspection Logs (${state.totalAudits})',
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const Text(
                      'Append-Only · Deletion Protected',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ),
              ),
              adminHairlineDivider(),
              if (state.audits.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'No classification audits match the criteria.',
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
                  itemCount: state.audits.length,
                  separatorBuilder: (_, _) => adminHairlineDivider(),
                  itemBuilder: (context, index) =>
                      _AuditScanRow(audit: state.audits[index]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AuditScanRow extends StatelessWidget {
  final AdminAuditModel audit;

  const _AuditScanRow({required this.audit});

  @override
  Widget build(BuildContext context) {
    final isFresh = audit.isFresh;

    final leadingIcon = Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: isFresh ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        isFresh
            ? CupertinoIcons.checkmark_seal_fill
            : CupertinoIcons.xmark_seal_fill,
        size: 16,
        color: isFresh ? const Color(0xFF047857) : const Color(0xFFDC2626),
      ),
    );

    final titleRow = Row(
      children: [
        Text(
          'Scan #${audit.scanId}',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111111),
            fontFeatures: [ui.FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5F7),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            audit.regionType.toUpperCase(),
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF525252),
            ),
          ),
        ),
      ],
    );

    final subtitleText = Text(
      'Inspector: ${audit.inspector.name} (${audit.inspector.email})',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 12,
        color: Color(0xFF71717A),
      ),
    );

    final verdictBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isFresh ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${audit.label} · ${(audit.confidence * 100).toStringAsFixed(1)}%',
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: isFresh ? const Color(0xFF047857) : const Color(0xFFDC2626),
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
    );

    final timestampText = Text(
      formatAdminDate(audit.createdAt),
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 12,
        color: Color(0xFF71717A),
        fontFeatures: [ui.FontFeature.tabularFigures()],
      ),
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
                    leadingIcon,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titleRow,
                          const SizedBox(height: 2),
                          subtitleText,
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 46),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [verdictBadge, timestampText],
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
              leadingIcon,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleRow,
                    const SizedBox(height: 2),
                    subtitleText,
                  ],
                ),
              ),
              const SizedBox(width: 12),
              verdictBadge,
              const SizedBox(width: 12),
              timestampText,
            ],
          ),
        );
      },
    );
  }
}
