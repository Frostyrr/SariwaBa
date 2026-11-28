import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../constants/theme/app_typography.dart';
import '../../models/auth/user_model.dart';

/// Action descriptor rendered inside [UserAccountMenu]'s monochrome popover.
class UserAccountMenuItem {
  final Key? key;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const UserAccountMenuItem({
    this.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });
}

/// Formats an all-caps or unformatted display name into clean title case
/// (e.g. `"MARC ELSON REBATO"` -> `"Marc Elson Rebato"`).
String formatUserTitleCase(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final isAllUpper = trimmed == trimmed.toUpperCase();
  final isAllLower = trimmed == trimmed.toLowerCase();
  if (!isAllUpper && !isAllLower) {
    return trimmed;
  }
  return trimmed
      .split(RegExp(r'\s+'))
      .map((word) {
        if (word.isEmpty) return '';
        final lower = word.toLowerCase();
        return '${lower[0].toUpperCase()}${lower.substring(1)}';
      })
      .join(' ');
}

/// Shared monochrome account trigger pill and right-aligned popover menu
/// following the SariwaBa "95% Monochrome + 5% Surgical Teal" design system.
class UserAccountMenu extends StatefulWidget {
  final UserModel user;
  final bool showLabel;
  final List<UserAccountMenuItem> primaryItems;
  final UserAccountMenuItem? signOutItem;
  final String tooltip;

  const UserAccountMenu({
    super.key,
    required this.user,
    this.showLabel = true,
    required this.primaryItems,
    this.signOutItem,
    this.tooltip = 'Account details',
  });

  @override
  State<UserAccountMenu> createState() => _UserAccountMenuState();
}

class _UserAccountMenuState extends State<UserAccountMenu> {
  final GlobalKey _triggerKey = GlobalKey();
  bool _isOpen = false;
  bool _isHovered = false;

  void _openMenu() {
    if (_isOpen) return;

    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final triggerOffset = renderBox.localToGlobal(Offset.zero);
    final triggerSize = renderBox.size;

    setState(() => _isOpen = true);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close account menu',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (dialogContext, animation, _) {
        final mediaQuery = MediaQuery.of(dialogContext);
        final screenWidth = mediaQuery.size.width;
        final screenHeight = mediaQuery.size.height;

        const double menuWidth = 248.0;
        const double edgeMargin = 12.0;
        final double desiredLeft =
            triggerOffset.dx + triggerSize.width - menuWidth;
        final double left = desiredLeft.clamp(
          edgeMargin,
          math.max(edgeMargin, screenWidth - menuWidth - edgeMargin),
        );
        final double top = (triggerOffset.dy + triggerSize.height + 8.0).clamp(
          edgeMargin,
          math.max(edgeMargin, screenHeight - 240.0),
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
                    child: _UserAccountPopoverCard(
                      width: menuWidth,
                      user: widget.user,
                      primaryItems: widget.primaryItems,
                      signOutItem: widget.signOutItem,
                      onDismiss: () => Navigator.of(dialogContext).pop(),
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
    final firstName = widget.user.displayName.trim().split(RegExp(r'\s+')).first;
    final borderColor = _isOpen || _isHovered
        ? Colors.black.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.10);

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            key: _triggerKey,
            behavior: HitTestBehavior.opaque,
            onTap: _openMenu,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              height: 38,
              padding: widget.showLabel
                  ? const EdgeInsets.fromLTRB(5, 4, 12, 4)
                  : const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MonochromeAvatar(user: widget.user, size: 28),
                  if (widget.showLabel) ...[
                    const SizedBox(width: 8),
                    Text(
                      firstName,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _isOpen ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MonochromeAvatar extends StatelessWidget {
  final UserModel user;
  final double size;

  const _MonochromeAvatar({required this.user, required this.size});

  @override
  Widget build(BuildContext context) {
    final pictureUrl = user.profilePicture?.trim();
    final initial = user.displayName.trim().isNotEmpty
        ? user.displayName.trim()[0].toUpperCase()
        : 'U';

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: pictureUrl != null && pictureUrl.isNotEmpty
            ? Image.network(
                pictureUrl,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildInitials(initial),
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : _buildInitials(initial),
              )
            : _buildInitials(initial),
      ),
    );
  }

  Widget _buildInitials(String initial) {
    return ColoredBox(
      color: const Color(0xFF111111),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: size * 0.43,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: Colors.white,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _UserAccountPopoverCard extends StatelessWidget {
  final double width;
  final UserModel user;
  final List<UserAccountMenuItem> primaryItems;
  final UserAccountMenuItem? signOutItem;
  final VoidCallback onDismiss;

  const _UserAccountPopoverCard({
    required this.width,
    required this.user,
    required this.primaryItems,
    required this.signOutItem,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final formattedName = formatUserTitleCase(user.displayName);

    return FocusScope(
      autofocus: true,
      child: Container(
        key: const Key('user_account_popover'),
        width: width,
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
              // Compact identity header (no duplicate avatar)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formattedName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.1,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ],
                ),
              ),

              if (primaryItems.isNotEmpty) ...[
                _HairlineDivider(),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in primaryItems)
                        _MonochromeMenuRow(
                          item: item,
                          onPressed: () {
                            onDismiss();
                            item.onTap();
                          },
                        ),
                    ],
                  ),
                ),
              ],

              if (signOutItem != null) ...[
                _HairlineDivider(),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: _MonochromeMenuRow(
                    item: signOutItem!,
                    onPressed: () {
                      onDismiss();
                      signOutItem!.onTap();
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HairlineDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      color: Colors.black.withValues(alpha: 0.06),
    );
  }
}

class _MonochromeMenuRow extends StatefulWidget {
  final UserAccountMenuItem item;
  final VoidCallback onPressed;

  const _MonochromeMenuRow({
    required this.item,
    required this.onPressed,
  });

  @override
  State<_MonochromeMenuRow> createState() => _MonochromeMenuRowState();
}

class _MonochromeMenuRowState extends State<_MonochromeMenuRow> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final active = _isHovered || _isFocused;
    final isDestructive = widget.item.isDestructive;

    final Color bgColor = active
        ? (isDestructive ? const Color(0xFFFEF2F2) : const Color(0xFFF5F5F7))
        : Colors.transparent;
    final Color iconColor = isDestructive
        ? const Color(0xFFDC2626)
        : (active ? const Color(0xFF111111) : const Color(0xFF525252));
    final Color labelColor = isDestructive
        ? const Color(0xFFDC2626)
        : const Color(0xFF111111);

    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _isHovered = v),
      onShowFocusHighlight: (v) => setState(() => _isFocused = v),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: widget.item.key,
          onTap: widget.onPressed,
          borderRadius: BorderRadius.circular(10),
          hoverColor: Colors.transparent,
          splashColor: isDestructive
              ? const Color(0x1ADC2626)
              : Colors.black.withValues(alpha: 0.05),
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(widget.item.icon, size: 16, color: iconColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                      color: labelColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
