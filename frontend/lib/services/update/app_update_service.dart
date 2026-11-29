import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/config/app_config.dart';
import '../../constants/theme/app_typography.dart';

class AppUpdateInfo {
  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String notes;

  const AppUpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    this.notes = '',
  });
}

class AppUpdateService {
  static const MethodChannel _channel = MethodChannel(
    'com.sariwaba.app/file_export',
  );
  static bool _checkedThisSession = false;

  static Future<void> checkAndPromptIfAvailable(BuildContext context) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_checkedThisSession) return;
    _checkedThisSession = true;

    final info = await _fetchAvailableUpdate();
    if (info == null || !context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _AppUpdateDialog(info: info),
    );
  }

  static Future<AppUpdateInfo?> _fetchAvailableUpdate() async {
    try {
      final appInfo = await _channel.invokeMapMethod<String, dynamic>(
        'getAppInfo',
      );
      final localCode = (appInfo?['versionCode'] as num?)?.toInt() ?? 0;
      if (localCode <= 0) return null;

      final dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final response = await dio.get<Map<String, dynamic>>(
        '/api/v1/app/latest/',
      );
      final data = response.data;
      if (data == null || data['available'] != true) return null;

      final remoteCode = (data['version_code'] as num?)?.toInt() ?? 0;
      final apkPath = data['apk_url'] as String?;
      if (remoteCode <= localCode || apkPath == null || apkPath.isEmpty) {
        return null;
      }

      final resolvedUrl = apkPath.startsWith('http')
          ? apkPath
          : '${AppConfig.apiBaseUrl}${apkPath.startsWith('/') ? '' : '/'}$apkPath';

      return AppUpdateInfo(
        versionCode: remoteCode,
        versionName: (data['version_name'] as String?) ?? 'New',
        apkUrl: resolvedUrl,
        notes: (data['notes'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> downloadAndInstall(
    AppUpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    final savePath = '${Directory.systemTemp.path}/sariwaba-update.apk';
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(minutes: 2),
      ),
    );
    await dio.download(
      info.apkUrl,
      savePath,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      },
    );
    await _channel.invokeMethod<bool>('installApk', <String, dynamic>{
      'path': savePath,
    });
  }
}

class _AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;

  const _AppUpdateDialog({required this.info});

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _error;

  Future<void> _startUpdate() async {
    setState(() {
      _isDownloading = true;
      _progress = 0.0;
      _error = null;
    });
    try {
      await AppUpdateService.downloadAndInstall(
        widget.info,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _error = 'Download failed. Make sure you are connected to the laptop.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
      ),
      title: Text(
        'Update Available (v${widget.info.versionName})',
        style: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Color(0xFF111111),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.info.notes.isNotEmpty
                ? widget.info.notes
                : 'A newer version of SariwaBa is ready to install from your laptop.',
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 13.5,
              height: 1.4,
              color: Color(0xFF52525B),
            ),
          ),
          if (_isDownloading) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                minHeight: 6,
                backgroundColor: const Color(0xFFF4F4F5),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF0D9488),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _progress > 0
                  ? 'Downloading... ${(_progress * 100).round()}%'
                  : 'Starting download...',
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                color: Color(0xFF71717A),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                color: Color(0xFFDC2626),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (!_isDownloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Later',
              style: TextStyle(color: Color(0xFF71717A)),
            ),
          ),
        FilledButton(
          onPressed: _isDownloading ? null : _startUpdate,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF111111),
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
          ),
          child: Text(_isDownloading ? 'Downloading...' : 'Update Now'),
        ),
      ],
    );
  }
}
