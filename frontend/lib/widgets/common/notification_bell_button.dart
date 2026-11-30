import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/theme/app_typography.dart';
import '../../controllers/notifications/notification_controller.dart';
import '../../models/notifications/app_notification.dart';

/// Monochrome notification bell trigger + right-aligned popover feed.
/// Safely degrades to an empty feed if rendered outside a [ProviderScope]
/// (e.g., isolated widget tests).
class NotificationBellButton extends StatefulWidget {
  final double size;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onTapFallback;

  const NotificationBellButton({
    super.key,
    this.size = 38,
    this.onNavigate,
    this.onTapFallback,
  });

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _isOpen = false;
  bool _isHovered = false;

  ProviderContainer? _tryContainer() {
    try {
      return ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  void _openPopover(
    List<AppNotification> initialItems,
    ProviderContainer? container,
  ) {
    if (_isOpen) return;
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    setState(() => _isOpen = true);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close notifications',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (dialogContext, animation, _) {
        final mediaQuery = MediaQuery.of(dialogContext);
        final screenWidth = mediaQuery.size.width;
        final screenHeight = mediaQuery.size.height;

        final double menuWidth = math.min(328.0, screenWidth - 24.0);
        const double edgeMargin = 12.0;
        final double desiredLeft = offset.dx + size.width - menuWidth;
        final double left = desiredLeft.clamp(
          edgeMargin,
          math.max(edgeMargin, screenWidth - menuWidth - edgeMargin),
        );
        final double top = (offset.dy + size.height + 8.0).clamp(
          edgeMargin,
          math.max(edgeMargin, screenHeight - 260.0),
        );

        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              child: Material(
                color: Colors.transparent,
                child: FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
                    alignment: Alignment.topRight,
                    child: _NotificationPopoverContent(
                      width: menuWidth,
                      container: container,
                      fallbackItems: initialItems,
                      onDismiss: () => Navigator.of(dialogContext).pop(),
                      onNavigate: widget.onNavigate,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ).then((_) {
      if (mounted) {
        setState(() => _isOpen = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasProviderScope = _tryContainer() != null;
    if (!hasProviderScope) {
      return _buildBell(context, const <AppNotification>[], null);
    }
    return Consumer(
      builder: (context, ref, _) {
        final items = ref.watch(appNotificationsProvider);
        final container = ProviderScope.containerOf(context, listen: false);
        return _buildBell(context, items, container);
      },
    );
  }

  Widget _buildBell(
    BuildContext context,
    List<AppNotification> items,
    ProviderContainer? container,
  ) {
    final unreadCount = items.where((n) => !n.isRead).length;

    final borderColor = _isOpen || _isHovered
        ? Colors.black.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.10);

    return Tooltip(
      message: 'Notifications',
      child: Semantics(
        button: true,
        label: unreadCount > 0
            ? 'Notifications ($unreadCount unread)'
            : 'Notifications',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            key: _triggerKey,
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (container == null && widget.onTapFallback != null) {
                widget.onTapFallback!();
                return;
              }
              _openPopover(items, container);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Center(
                    child: Icon(
                      CupertinoIcons.bell,
                      size: 17,
                      color: Color(0xFF111111),
                    ),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1.5,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F766E),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Center(
                          child: Text(
                            unreadCount > 9 ? '9+' : '$unreadCount',
                            style: const TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationPopoverContent extends StatefulWidget {
  final double width;
  final ProviderContainer? container;
  final List<AppNotification> fallbackItems;
  final VoidCallback onDismiss;
  final ValueChanged<String>? onNavigate;

  const _NotificationPopoverContent({
    required this.width,
    required this.container,
    required this.fallbackItems,
    required this.onDismiss,
    this.onNavigate,
  });

  @override
  State<_NotificationPopoverContent> createState() =>
      _NotificationPopoverContentState();
}

class _NotificationPopoverContentState
    extends State<_NotificationPopoverContent> {
  @override
  Widget build(BuildContext context) {
    final items = widget.container != null
        ? widget.container!.read(appNotificationsProvider)
        : widget.fallbackItems;
    final unreadCount = items.where((n) => !n.isRead).length;

    return FocusScope(
      autofocus: true,
      child: Container(
        key: const Key('notification_popover'),
        width: widget.width,
        constraints: const BoxConstraints(maxHeight: 400),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.black.withValues(alpha: 0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
                child: Row(
                  children: [
                    const Flexible(
                      child: Text(
                        'Notifications',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.15,
                          color: Color(0xFF111111),
                        ),
                      ),
                    ),
                    if (unreadCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$unreadCount',
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111111),
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (unreadCount > 0 && widget.container != null)
                      TextButton(
                        onPressed: () {
                          widget.container!
                              .read(notificationControllerProvider.notifier)
                              .markAllAsRead(items.map((e) => e.id));
                          setState(() {});
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF0F766E),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        child: const Text('Mark all read'),
                      ),
                  ],
                ),
              ),
              Container(height: 1, color: Colors.black.withValues(alpha: 0.06)),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.bell_slash,
                        size: 22,
                        color: Color(0xFFA1A1AA),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "You're all caught up",
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF111111),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Scan alerts and inspection notices appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12,
                          color: Color(0xFF71717A),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(6),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _NotificationRow(
                        item: item,
                        onTap: () {
                          if (widget.container != null) {
                            widget.container!
                                .read(notificationControllerProvider.notifier)
                                .markAsRead(item.id);
                          }
                          widget.onDismiss();
                          if (item.targetNav != null) {
                            widget.onNavigate?.call(item.targetNav!);
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationRow extends StatefulWidget {
  final AppNotification item;
  final VoidCallback onTap;

  const _NotificationRow({
    required this.item,
    required this.onTap,
  });

  @override
  State<_NotificationRow> createState() => _NotificationRowState();
}

class _NotificationRowState extends State<_NotificationRow> {
  bool _isHovered = false;

  ({IconData icon, Color iconColor, Color badgeBg}) _style() {
    switch (widget.item.severity) {
      case AppNotificationSeverity.alert:
        return (
          icon: CupertinoIcons.exclamationmark_circle_fill,
          iconColor: const Color(0xFFDC2626),
          badgeBg: const Color(0xFFFEF2F2),
        );
      case AppNotificationSeverity.warning:
        return (
          icon: CupertinoIcons.exclamationmark_triangle_fill,
          iconColor: const Color(0xFFD97706),
          badgeBg: const Color(0xFFFFFBEB),
        );
      case AppNotificationSeverity.success:
        return (
          icon: CupertinoIcons.checkmark_circle_fill,
          iconColor: const Color(0xFF0F766E),
          badgeBg: const Color(0xFFECFDF5),
        );
      case AppNotificationSeverity.info:
        return (
          icon: CupertinoIcons.info_circle_fill,
          iconColor: const Color(0xFF111111),
          badgeBg: const Color(0xFFF5F5F7),
        );
    }
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final style = _style();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _isHovered ? const Color(0xFFF5F5F7) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: style.badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(style.icon, size: 15, color: style.iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 13,
                              fontWeight: widget.item.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                              letterSpacing: -0.1,
                              color: const Color(0xFF111111),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _relativeTime(widget.item.timestamp),
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11,
                            color: Color(0xFF71717A),
                          ),
                        ),
                        if (!widget.item.isRead) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F766E),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        color: Color(0xFF525252),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
