import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

const MethodChannel _fileExportChannel = MethodChannel(
  'com.sariwaba.app/file_export',
);

Future<bool> downloadCsvFile(String filename, String csvContent) async {
  final payload = '\uFEFF$csvContent';
  if (Platform.isAndroid) {
    try {
      final saved = await _fileExportChannel.invokeMethod<String>(
        'saveToDownloads',
        <String, dynamic>{
          'filename': filename,
          'content': payload,
        },
      );
      if (saved != null && saved.isNotEmpty) {
        return true;
      }
    } on MissingPluginException {
      // Fall through to file-system fallback in headless unit tests.
    } catch (_) {
      return false;
    }
  }

  try {
    final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    Directory targetDir = Directory.systemTemp;
    if (home != null && home.isNotEmpty) {
      final downloads = Directory('$home${Platform.pathSeparator}Downloads');
      if (await downloads.exists()) {
        targetDir = downloads;
      }
    }
    final file = File('${targetDir.path}${Platform.pathSeparator}$filename');
    await file.writeAsBytes(utf8.encode(payload), flush: true);
    return true;
  } catch (_) {
    return false;
  }
}
