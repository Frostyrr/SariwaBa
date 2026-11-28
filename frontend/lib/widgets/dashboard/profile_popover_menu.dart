import '../common/sariwa_scrollbar.dart';
import '../common/user_account_menu.dart';
import '../common/user_avatar.dart';
import 'dart:math' as math;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../constants/theme/app_colors.dart';
import '../../constants/theme/app_typography.dart';
import '../../models/auth/user_model.dart';

/// Reusable profile button and anchored popover menu inspired by ChatGPT's
/// bottom-left sidebar account menu pattern.
class ProfilePopoverButton extends StatefulWidget {
  final UserModel? user;
  final bool isGuestUser;
  final bool isCollapsed;
  final ValueChanged<String> onNavSelected;
  final VoidCallback onSignOut;
  final VoidCallback onSignIn;

  const ProfilePopoverButton({
    super.key,
    required this.user,
    required this.isGuestUser,
    this.isCollapsed = false,
    required this.onNavSelected,
    required this.onSignOut,
    required this.onSignIn,
  });

  @override
  State<ProfilePopoverButton> createState() => _ProfilePopoverButtonState();
}

class _ProfilePopoverButtonState extends State<ProfilePopoverButton> {
  final GlobalKey _buttonKey = GlobalKey();
  bool _isOpen = false;
  bool _isButtonHovered = false;

  void _togglePopover() {
    if (_isOpen) return;

    final renderBox =
        _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    setState(() => _isOpen = true);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss Profile Menu',
      barrierColor: Colors.transparent,
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        final mediaQuery = MediaQuery.of(dialogContext);
        final screenWidth = mediaQuery.size.width;
        final screenHeight = mediaQuery.size.height;

        const double menuWidth = 248.0;
        final left = offset.dx.clamp(12.0, screenWidth - menuWidth - 12.0);

        // Prefer opening upwards above the profile button
        final fitsAbove = offset.dy >= 280;
        final double? bottom = fitsAbove
            ? (screenHeight - offset.dy + 8.0)
            : null;
        final double? top = fitsAbove
            ? null
            : (offset.dy + size.height + 8.0).clamp(12.0, screenHeight - 280.0);

        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              bottom: bottom,
              child: Material(
                color: Colors.transparent,
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                  child: ScaleTransition(
                    scale: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                    alignment: fitsAbove
                        ? Alignment.bottomLeft
                        : Alignment.topLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: menuWidth,
                        maxHeight: math.min(380.0, screenHeight - 32.0),
                      ),
                      child: _ProfilePopoverCard(
                        user: widget.user,
                        isGuestUser: widget.isGuestUser,
                        onClose: () => Navigator.of(dialogContext).pop(),
                        onNavSelected: (nav) {
                          Navigator.of(dialogContext).pop();
                          widget.onNavSelected(nav);
                        },
                        onSignOut: () {
                          Navigator.of(dialogContext).pop();
                          widget.onSignOut();
                        },
                        onSignIn: () {
                          Navigator.of(dialogContext).pop();
                          widget.onSignIn();
                        },
                      ),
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
    final displayName = widget.user?.displayName ?? 'Evaluator';
    final email = widget.user?.email ?? 'Guest Session';

    if (widget.isCollapsed) {
      return Center(
        child: Tooltip(
          message: widget.isGuestUser ? 'Guest Mode (Click for menu)' : '$displayName (Click for menu)',
          preferBelow: false,
          child: MouseRegion(
            onEnter: (_) => setState(() => _isButtonHovered = true),
            onExit: (_) => setState(() => _isButtonHovered = false),
            child: InkWell(
              key: _buttonKey,
              onTap: _togglePopover,
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isOpen || _isButtonHovered
                      ? SariwaColors.brandPrimary.withValues(alpha: 0.16)
                      : Colors.transparent,
                  border: Border.all(
                    color: _isOpen
                        ? SariwaColors.brandPrimary.withValues(alpha: 0.4)
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: UserAvatar(user: widget.user, radius: 18),
              ),
            ),
          ),
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isButtonHovered = true),
      onExit: (_) => setState(() => _isButtonHovered = false),
      child: InkWell(
        key: _buttonKey,
        onTap: _togglePopover,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _isOpen
                ? SariwaColors.brandPrimary.withValues(alpha: 0.12)
                : _isButtonHovered
                    ? SariwaColors.cardSurfaceLight.withValues(alpha: 0.6)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isOpen
                  ? SariwaColors.brandPrimary.withValues(alpha: 0.3)
                  : _isButtonHovered
                      ? SariwaColors.surfaceSlateSubtle
                      : Colors.transparent,
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              UserAvatar(user: widget.user, radius: 17),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: AppTypography.defaultLetterSpacing,
                        color: SariwaColors.textPrimaryDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      email,
                      style: const TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 12,
                        fontWeight: FontWeight.w300,
                        letterSpacing: AppTypography.defaultLetterSpacing,
                        color: SariwaColors.textSecondaryDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                _isOpen
                    ? CupertinoIcons.chevron_down
                    : CupertinoIcons.chevron_up,
                size: 14,
                color: SariwaColors.inkSlateSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The floating anchored popover card containing user profile info and actions.
class _ProfilePopoverCard extends StatelessWidget {
  final UserModel? user;
  final bool isGuestUser;
  final VoidCallback onClose;
  final ValueChanged<String> onNavSelected;
  final VoidCallback onSignOut;
  final VoidCallback onSignIn;

  const _ProfilePopoverCard({
    required this.user,
    required this.isGuestUser,
    required this.onClose,
    required this.onNavSelected,
    required this.onSignOut,
    required this.onSignIn,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = user != null
        ? formatUserTitleCase(user!.displayName)
        : 'Guest Evaluator';
    final email = user?.email ?? 'Session active on device';
    final isAdmin = user?.isAdmin ?? false;

    return FocusScope(
      autofocus: true,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.black.withValues(alpha: 0.08),
            width: 1.0,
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
          child: SariwaScrollbar(
            builder: (context, controller) => SingleChildScrollView(
              controller: controller,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Compact Identity Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                displayName,
                                style: const TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.15,
                                  color: Color(0xFF111111),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isAdmin
                                    ? const Color(0xFF111111)
                                    : const Color(0xFFF5F5F7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isAdmin
                                    ? 'Admin'
                                    : isGuestUser
                                        ? 'Guest'
                                        : 'Inspector',
                                style: TextStyle(
                                  fontFamily: 'Geist',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: isAdmin
                                      ? Colors.white
                                      : const Color(0xFF525252),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: const TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            letterSpacing: -0.1,
                            color: Color(0xFF71717A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  Container(
                    height: 1,
                    color: Colors.black.withValues(alpha: 0.06),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Menu Option 1: Account Settings
                        _PopoverMenuItem(
                          key: const Key('popover_account_settings'),
                          icon: CupertinoIcons.gear_alt,
                          title: 'Account Settings',
                          onTap: () => onNavSelected('Settings'),
                        ),

                        // Menu Option 2: How It Works
                        _PopoverMenuItem(
                          key: const Key('popover_how_it_works'),
                          icon: CupertinoIcons.lightbulb,
                          title: 'How It Works',
                          onTap: () => onNavSelected('HowItWorks'),
                        ),

                        // Menu Option 3: Help & FAQs
                        _PopoverMenuItem(
                          key: const Key('popover_help_faqs'),
                          icon: CupertinoIcons.question_circle,
                          title: 'Help & FAQs',
                          onTap: () => onNavSelected('Help'),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    height: 1,
                    color: Colors.black.withValues(alpha: 0.06),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: isGuestUser
                        ? _PopoverMenuItem(
                            key: const Key('popover_sign_in'),
                            icon: CupertinoIcons.arrow_right_circle,
                            title: 'Sign In with Google',
                            onTap: onSignIn,
                          )
                        : _PopoverMenuItem(
                            key: const Key('popover_log_out'),
                            icon: CupertinoIcons.square_arrow_right,
                            title: 'Log Out',
                            iconColor: const Color(0xFFDC2626),
                            hoverIconColor: const Color(0xFFDC2626),
                            textColor: const Color(0xFFDC2626),
                            hoverColor: const Color(0xFFFEF2F2),
                            onTap: onSignOut,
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

class _PopoverMenuItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? hoverIconColor;
  final Color? textColor;
  final Color? hoverColor;

  const _PopoverMenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
    this.hoverIconColor,
    this.textColor,
    this.hoverColor,
  });

  @override
  State<_PopoverMenuItem> createState() => _PopoverMenuItemState();
}

class _PopoverMenuItemState extends State<_PopoverMenuItem> {
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final effectiveHover = _isHovered || _isFocused;
    final bg = effectiveHover
        ? (widget.hoverColor ?? const Color(0xFFF5F5F7))
        : Colors.transparent;
    final effectiveIconColor = effectiveHover
        ? (widget.hoverIconColor ?? const Color(0xFF111111))
        : (widget.iconColor ?? const Color(0xFF525252));

    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (val) => setState(() => _isFocused = val),
      onShowHoverHighlight: (val) => setState(() => _isHovered = val),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(10),
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: 16,
                  color: effectiveIconColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                      color: widget.textColor ?? const Color(0xFF111111),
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
