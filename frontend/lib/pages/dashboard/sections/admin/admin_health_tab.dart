import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../../constants/theme/app_typography.dart';
import '../../../../controllers/admin/admin_controller.dart';
import 'admin_shared_widgets.dart';

/// Tab 4: System Health Monitoring (Database, ML Model Bundle, API Throughput).
class AdminHealthTab extends StatelessWidget {
  final AdminState state;

  const AdminHealthTab({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final health = state.health;
    final db = health?.database;
    final ml = health?.mlModel;
    final api = health?.apiThroughput;

    final dbCard = AdminSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      db?.isHealthy == true
                          ? CupertinoIcons.check_mark_circled_solid
                          : CupertinoIcons.exclamationmark_triangle_fill,
                      color: db?.isHealthy == true
                          ? const Color(0xFF047857)
                          : const Color(0xFFDC2626),
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Database Engine Health',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111111),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: db?.isHealthy == true
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  db?.status ?? 'UNKNOWN',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: db?.isHealthy == true
                        ? const Color(0xFF047857)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AdminMetricRow(
            label: 'Vendor / Driver',
            value: db?.vendor.toUpperCase() ?? 'SQLITE',
          ),
          AdminMetricRow(
            label: 'Connection Ping Latency',
            value: '${db?.latencyMs.toStringAsFixed(2) ?? '0.0'} ms',
          ),
          const AdminMetricRow(
            label: 'Connection Pool Status',
            value: 'Active & Connected',
          ),
        ],
      ),
    );

    final mlCard = AdminSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.circle_grid_hex_fill,
                      color: Color(0xFF0F766E),
                      size: 17,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Machine Learning Model Bundle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111111),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  ml?.status ?? 'READY',
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AdminMetricRow(
            label: 'Neural Architecture',
            value: ml?.architecture ?? 'MobileNetV3-Small',
          ),
          AdminMetricRow(
            label: 'Checkpoint Checksum',
            value: ml?.checkpointName ?? 'sariwaba_mobilenetv3_best.pth',
          ),
          AdminMetricRow(
            label: 'Hardware Device',
            value: ml?.device.toUpperCase() ?? 'CPU',
          ),
          AdminMetricRow(
            label: 'Input Tensor Shape',
            value: ml?.inputResolution ?? '224x224 px',
          ),
          AdminMetricRow(
            label: 'Classes Output',
            value: (ml?.classes ?? ['Fresh', 'Not Fresh']).join(' · '),
          ),
          AdminMetricRow(
            label: 'File Size on Disk',
            value:
                '${((ml?.checkpointSizeBytes ?? 0) / (1024 * 1024)).toStringAsFixed(2)} MB',
          ),
        ],
      ),
    );

    final apiCard = AdminSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'API Request Volume & Error Distribution',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111111),
            ),
          ),
          const SizedBox(height: 12),
          AdminMetricRow(
            label: 'Total Tracked Telemetry Calls',
            value: api?.totalRequestsTracked.toString() ?? '0',
          ),
          AdminMetricRow(
            label: 'HTTP 2xx (Success)',
            value: api?.successCount.toString() ?? '0',
          ),
          AdminMetricRow(
            label: 'HTTP 4xx (Client / Validation Rejections)',
            value: api?.clientErrorCount.toString() ?? '0',
          ),
          AdminMetricRow(
            label: 'HTTP 5xx (Server / Inference Errors)',
            value: api?.serverErrorCount.toString() ?? '0',
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        if (isWide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: dbCard),
                  const SizedBox(width: 14),
                  Expanded(child: mlCard),
                ],
              ),
              const SizedBox(height: 14),
              apiCard,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            dbCard,
            const SizedBox(height: 14),
            mlCard,
            const SizedBox(height: 14),
            apiCard,
          ],
        );
      },
    );
  }
}
