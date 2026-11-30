import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../../constants/theme/app_typography.dart';
import '../../../../controllers/admin/admin_controller.dart';
import 'admin_shared_widgets.dart';

/// Tab 2: Diagnostic Freshness Distribution, Rejections & Latency.
class AdminTelemetryTab extends StatelessWidget {
  final AdminState state;

  const AdminTelemetryTab({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final dist = state.stats?.distribution;
    final conf = state.stats?.confidence;
    final rej = state.stats?.rejections;
    final latency = state.stats?.latency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSurfaceCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Diagnostic Freshness Distribution',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111111),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Distribution ratio across all neural network predictions.',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 13,
                  color: Color(0xFF71717A),
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 12,
                  child: Row(
                    children: [
                      Expanded(
                        flex: (dist?.freshCount ?? 1).clamp(1, 100000),
                        child: Container(color: const Color(0xFF0F766E)),
                      ),
                      Expanded(
                        flex: (dist?.notFreshCount ?? 1).clamp(1, 100000),
                        child: Container(color: const Color(0xFFDC2626)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F766E),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Fresh: ${dist?.freshCount ?? 0} (${dist?.freshnessRate.toStringAsFixed(1) ?? 0}%)',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF111111),
                          fontFeatures: [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFDC2626),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Not Fresh: ${dist?.notFreshCount ?? 0}',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF111111),
                          fontFeatures: [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Eye: ${dist?.eyeScans ?? 0} · Gill: ${dist?.gillScans ?? 0}',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12.5,
                      color: Color(0xFF71717A),
                      fontFeatures: [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 720;

            final rejCard = AdminSurfaceCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Text(
                          'Unsupported Image Rejections',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111111),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${rej?.rejectionRate.toStringAsFixed(1) ?? '0.0'}% rate',
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
                            fontFeatures: [ui.FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total validation rejections: ${rej?.totalRejections ?? 0} / ${rej?.totalRequests ?? 0} requests',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      color: Color(0xFF71717A),
                      fontFeatures: [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AdminMetricRow(
                    label: 'Unsupported File Type / MIME',
                    value: '${rej?.rejectionsByReason['unsupported_type'] ?? 0}',
                  ),
                  AdminMetricRow(
                    label: 'Dimensions Out of Range (<32px or >4096px)',
                    value: '${rej?.rejectionsByReason['dimensions'] ?? 0}',
                  ),
                  AdminMetricRow(
                    label: 'File Exceeds Size Limit (>5MB)',
                    value: '${rej?.rejectionsByReason['size'] ?? 0}',
                  ),
                  AdminMetricRow(
                    label: 'Corrupted / Unidentifiable Stream',
                    value: '${rej?.rejectionsByReason['corrupted'] ?? 0}',
                  ),
                  AdminMetricRow(
                    label: 'Invalid Anatomical Region Type',
                    value: '${rej?.rejectionsByReason['invalid_region'] ?? 0}',
                  ),
                ],
              ),
            );

            final latencyCard = AdminSurfaceCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Inference Latency & Confidence',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111111),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'PyTorch runtime latency and average model certainty.',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      color: Color(0xFF71717A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AdminMetricRow(
                    label: 'Average Latency',
                    value:
                        '${latency?.averageLatencyMs.toStringAsFixed(1) ?? '—'} ms',
                  ),
                  AdminMetricRow(
                    label: 'Median Latency',
                    value:
                        '${latency?.medianLatencyMs.toStringAsFixed(1) ?? '—'} ms',
                  ),
                  AdminMetricRow(
                    label: '95th Percentile (p95)',
                    value:
                        '${latency?.p95LatencyMs.toStringAsFixed(1) ?? '—'} ms',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: adminHairlineDivider(),
                  ),
                  AdminMetricRow(
                    label: 'Overall Avg Confidence',
                    value:
                        '${((conf?.averageConfidence ?? 0) * 100).toStringAsFixed(1)}%',
                  ),
                  AdminMetricRow(
                    label: 'Fresh Avg Confidence',
                    value:
                        '${((conf?.freshAvgConfidence ?? 0) * 100).toStringAsFixed(1)}%',
                  ),
                  AdminMetricRow(
                    label: 'Not Fresh Avg Confidence',
                    value:
                        '${((conf?.notFreshAvgConfidence ?? 0) * 100).toStringAsFixed(1)}%',
                  ),
                ],
              ),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: rejCard),
                  const SizedBox(width: 14),
                  Expanded(child: latencyCard),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                rejCard,
                const SizedBox(height: 14),
                latencyCard,
              ],
            );
          },
        ),
      ],
    );
  }
}
