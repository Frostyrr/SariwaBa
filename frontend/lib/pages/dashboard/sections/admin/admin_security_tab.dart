import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../constants/theme/app_typography.dart';
import '../../../../controllers/admin/admin_controller.dart';
import '../../../../models/admin/admin_security_model.dart';
import 'admin_shared_widgets.dart';

/// Tab 3: Security Monitoring & Append-Only Login Audit Trail.
class AdminSecurityTab extends StatelessWidget {
  final AdminState state;

  const AdminSecurityTab({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final sec = state.security;
    final metrics = sec?.metrics;
    final hasAnomaly = metrics?.suspiciousPatternDetected == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Monochrome Status Banner with surgical accent
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: hasAnomaly ? const Color(0xFFFEF2F2) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasAnomaly
                  ? const Color(0xFFFECACA)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            children: [
              Icon(
                hasAnomaly
                    ? CupertinoIcons.exclamationmark_triangle_fill
                    : CupertinoIcons.checkmark_shield_fill,
                color: hasAnomaly
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF0F766E),
                size: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasAnomaly
                          ? 'Suspicious Authentication Patterns Detected'
                          : 'No suspicious login anomalies detected. Authentication surface is stable.',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 13.5,
                        fontWeight:
                            hasAnomaly ? FontWeight.w600 : FontWeight.w500,
                        color: hasAnomaly
                            ? const Color(0xFF991B1B)
                            : const Color(0xFF111111),
                      ),
                    ),
                    if (hasAnomaly) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Detected ${sec?.suspiciousEvents.length ?? 0} security incident(s) (rapid failed attempts from same IP or account).',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // Security Metrics Strip
        AdminSurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stats = [
                _SecurityStat(
                  label: 'Total Logins',
                  value: metrics?.totalAttempts.toString() ?? '0',
                ),
                _SecurityStat(
                  label: 'Successful',
                  value: metrics?.successfulAttempts.toString() ?? '0',
                  valueColor: const Color(0xFF047857),
                ),
                _SecurityStat(
                  label: 'Failed (Total)',
                  value: metrics?.failedAttempts.toString() ?? '0',
                  valueColor: const Color(0xFFDC2626),
                ),
                _SecurityStat(
                  label: 'Failed (24h)',
                  value: metrics?.failedLast24h.toString() ?? '0',
                  valueColor: const Color(0xFFB45309),
                ),
                _SecurityStat(
                  label: 'Failure Rate',
                  value:
                      '${metrics?.failureRate.toStringAsFixed(1) ?? '0.0'}%',
                ),
              ];
              if (constraints.maxWidth >= 680) {
                return Row(
                  children: stats.map((s) => Expanded(child: s)).toList(),
                );
              }
              return Wrap(
                spacing: 12,
                runSpacing: 14,
                children: stats
                    .map(
                      (s) => SizedBox(
                        width: (constraints.maxWidth - 12) / 2,
                        child: s,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        // Append-Only Login Audit Trail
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
                  runSpacing: 6,
                  children: [
                    const Text(
                      'Append-Only Login Audit Trail',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111111),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'ZERO CREDENTIAL PERSISTENCE',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF525252),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              adminHairlineDivider(),
              if (sec?.recentLogs.isEmpty ?? true)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'No login audit events recorded yet.',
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
                  itemCount: sec!.recentLogs.length,
                  separatorBuilder: (_, _) => adminHairlineDivider(),
                  itemBuilder: (context, index) =>
                      _LoginAuditRow(log: sec.recentLogs[index]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SecurityStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SecurityStat({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
            color: valueColor ?? const Color(0xFF111111),
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 12,
            color: Color(0xFF71717A),
          ),
        ),
      ],
    );
  }
}

class _LoginAuditRow extends StatelessWidget {
  final LoginAuditModel log;

  const _LoginAuditRow({required this.log});

  @override
  Widget build(BuildContext context) {
    final isSuccess = log.isSuccess;
    final isSuspended = log.isSuspendedBlocked;

    final statusPill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSuccess
            ? const Color(0xFFECFDF5)
            : (isSuspended
                ? const Color(0xFFFFFBEB)
                : const Color(0xFFFEF2F2)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        log.status,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isSuccess
              ? const Color(0xFF047857)
              : (isSuspended
                  ? const Color(0xFFB45309)
                  : const Color(0xFFDC2626)),
        ),
      ),
    );

    final timestampText = Text(
      formatAdminDate(log.createdAt),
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
        final icon = Icon(
          isSuccess
              ? CupertinoIcons.checkmark_alt_circle
              : (isSuspended
                  ? CupertinoIcons.slash_circle
                  : CupertinoIcons.exclamationmark_circle),
          size: 16,
          color: isSuccess
              ? const Color(0xFF047857)
              : (isSuspended
                  ? const Color(0xFFD97706)
                  : const Color(0xFFDC2626)),
        );

        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              log.email.isNotEmpty ? log.email : 'Anonymous',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF111111),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'IP: ${log.ipAddress ?? '127.0.0.1'} · ${log.failureReason.isNotEmpty ? log.failureReason : 'Google OAuth Verify'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                color: Color(0xFF71717A),
              ),
            ),
          ],
        );

        if (isCompact) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    icon,
                    const SizedBox(width: 10),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 26),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [statusPill, timestampText],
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
              icon,
              const SizedBox(width: 12),
              Expanded(child: details),
              const SizedBox(width: 12),
              statusPill,
              const SizedBox(width: 12),
              timestampText,
            ],
          ),
        );
      },
    );
  }
}
