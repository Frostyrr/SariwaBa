enum AppNotificationSeverity {
  info,
  success,
  warning,
  alert,
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final AppNotificationSeverity severity;
  final DateTime timestamp;
  final bool isRead;
  final String? targetNav;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.severity,
    required this.timestamp,
    this.isRead = false,
    this.targetNav,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      severity: severity,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      targetNav: targetNav,
    );
  }
}
