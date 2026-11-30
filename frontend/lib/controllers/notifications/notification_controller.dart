import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/notifications/app_notification.dart';
import '../auth/auth_controller.dart';
import '../classification/classification_controller.dart';

class NotificationState {
  final Set<String> readIds;
  final Set<String> dismissedIds;

  const NotificationState({
    this.readIds = const {},
    this.dismissedIds = const {},
  });

  NotificationState copyWith({
    Set<String>? readIds,
    Set<String>? dismissedIds,
  }) {
    return NotificationState(
      readIds: readIds ?? this.readIds,
      dismissedIds: dismissedIds ?? this.dismissedIds,
    );
  }
}

/// Manages local read/dismissed notification state in device storage and
/// derives an in-app notification feed from existing auth & scan state
/// without requiring any extra backend database tables.
class NotificationController extends Notifier<NotificationState> {
  static const String _readStorageKey = 'sariwaba_notifications_read_v1';
  static const String _dismissedStorageKey =
      'sariwaba_notifications_dismissed_v1';

  final FlutterSecureStorage _storage;

  NotificationController({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  NotificationState build() {
    Future.microtask(_loadPersistedState);
    return const NotificationState();
  }

  Future<void> _loadPersistedState() async {
    try {
      final rawRead = await _storage.read(key: _readStorageKey);
      final rawDismissed = await _storage.read(key: _dismissedStorageKey);
      final readIds = rawRead != null && rawRead.isNotEmpty
          ? (jsonDecode(rawRead) as List<dynamic>)
              .map((e) => e.toString())
              .toSet()
          : <String>{};
      final dismissedIds = rawDismissed != null && rawDismissed.isNotEmpty
          ? (jsonDecode(rawDismissed) as List<dynamic>)
              .map((e) => e.toString())
              .toSet()
          : <String>{};
      state = state.copyWith(readIds: readIds, dismissedIds: dismissedIds);
    } catch (_) {
      // Ignore storage failures in ephemeral/test environments.
    }
  }

  Future<void> _persistState() async {
    try {
      await _storage.write(
        key: _readStorageKey,
        value: jsonEncode(state.readIds.toList()),
      );
      await _storage.write(
        key: _dismissedStorageKey,
        value: jsonEncode(state.dismissedIds.toList()),
      );
    } catch (_) {
      // Ignore storage failures in ephemeral/test environments.
    }
  }

  void markAsRead(String id) {
    if (state.readIds.contains(id)) return;
    state = state.copyWith(readIds: {...state.readIds, id});
    _persistState();
  }

  void markAllAsRead(Iterable<String> ids) {
    final next = {...state.readIds, ...ids};
    if (next.length == state.readIds.length) return;
    state = state.copyWith(readIds: next);
    _persistState();
  }

  void dismiss(String id) {
    state = state.copyWith(
      readIds: {...state.readIds, id},
      dismissedIds: {...state.dismissedIds, id},
    );
    _persistState();
  }
}

final notificationControllerProvider =
    NotifierProvider<NotificationController, NotificationState>(
  NotificationController.new,
);

/// Builds the live notification feed from current auth and classification state.
final appNotificationsProvider = Provider<List<AppNotification>>((ref) {
  final notifState = ref.watch(notificationControllerProvider);
  final authState = ref.watch(authControllerProvider);
  final classState = ref.watch(classificationControllerProvider);

  final items = <AppNotification>[];

  // 1. Guest session reminder
  if (authState.isGuest) {
    items.add(
      AppNotification(
        id: 'guest_mode_notice',
        title: 'Guest Session Active',
        body: 'Sign in with Google to save your Tilapia scans across devices.',
        severity: AppNotificationSeverity.info,
        timestamp: DateTime.now(),
        targetNav: 'Settings',
      ),
    );
  }

  // 2. Latest scan rejection / abstention notice
  if (classState.errorMessage != null &&
      classState.errorMessage!.trim().isNotEmpty) {
    final code = classState.errorCode ?? 'notice';
    items.add(
      AppNotification(
        id: 'scan_error_${code}_${classState.errorMessage.hashCode}',
        title: classState.isInputRejection
            ? 'Photo Needs Adjustment'
            : 'Inspection Alert',
        body: classState.errorMessage!,
        severity: classState.isInputRejection
            ? AppNotificationSeverity.warning
            : AppNotificationSeverity.alert,
        timestamp: DateTime.now(),
        targetNav: 'Inspection',
      ),
    );
  }

  // 3. Recent Not Fresh or low-confidence scans from history
  for (final scan in classState.history.take(15)) {
    final keyId = scan.scanId?.toString() ??
        (scan.createdAt?.millisecondsSinceEpoch.toString() ??
            scan.label.hashCode.toString());
    final pct = (scan.confidence * 100).toStringAsFixed(0);
    final region = (scan.regionType ?? 'tilapia').toUpperCase();

    if (scan.label == 'Not Fresh') {
      items.add(
        AppNotification(
          id: 'not_fresh_$keyId',
          title: 'Not Fresh Detected ($region)',
          body: 'Classified as Not Fresh with $pct% confidence.',
          severity: AppNotificationSeverity.alert,
          timestamp: scan.createdAt ?? DateTime.now(),
          targetNav: 'History',
        ),
      );
    } else if (scan.confidence < 0.70) {
      items.add(
        AppNotification(
          id: 'low_conf_$keyId',
          title: 'Borderline Confidence ($region)',
          body: 'Fresh reading at $pct%. Consider retaking in brighter light.',
          severity: AppNotificationSeverity.warning,
          timestamp: scan.createdAt ?? DateTime.now(),
          targetNav: 'History',
        ),
      );
    }
  }

  return items
      .where((item) => !notifState.dismissedIds.contains(item.id))
      .map((item) => item.copyWith(isRead: notifState.readIds.contains(item.id)))
      .toList();
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(appNotificationsProvider);
  return notifications.where((n) => !n.isRead).length;
});
