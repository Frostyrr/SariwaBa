import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/content/legal_content.dart';
import '../../constants/theme/app_typography.dart';

enum LegalDocument { privacy, terms }

/// Opens the Privacy Notice or Terms of Service in a modal dialog.
///
/// Uses a dialog instead of a route so the auth-driven router redirects
/// are not affected.
Future<void> showLegalDocument(BuildContext context, LegalDocument doc) {
  final isPrivacy = doc == LegalDocument.privacy;
  final title = isPrivacy ? 'Privacy Notice' : 'Terms of Service';
  final sections = isPrivacy ? privacyNoticeSections : termsOfServiceSections;

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF111111),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Version $legalVersion · Effective $legalEffectiveDate',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 12,
                            color: Color(0xFF71717A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                itemCount: sections.length,
                separatorBuilder: (_, _) => const SizedBox(height: 16),
                itemBuilder: (_, i) {
                  final s = sections[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.heading,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111111),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.body,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF52525B),
                        ),
                      ),
                    ],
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

/// "By continuing you agree to the Terms and acknowledge the Privacy Notice."
class LegalConsentNote extends StatefulWidget {
  final Color textColor;
  final Color linkColor;

  const LegalConsentNote({
    super.key,
    this.textColor = const Color(0xFF71717A),
    this.linkColor = const Color(0xFF111111),
  });

  @override
  State<LegalConsentNote> createState() => _LegalConsentNoteState();
}

class _LegalConsentNoteState extends State<LegalConsentNote> {
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()
      ..onTap = () => showLegalDocument(context, LegalDocument.terms);
    _privacyTap = TapGestureRecognizer()
      ..onTap = () => showLegalDocument(context, LegalDocument.privacy);
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: 11.5,
      height: 1.45,
      color: widget.textColor,
    );
    final link = base.copyWith(
      color: widget.linkColor,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(text: 'Terms of Service', style: link, recognizer: _termsTap),
          const TextSpan(text: ' and acknowledge our '),
          TextSpan(text: 'Privacy Notice', style: link, recognizer: _privacyTap),
          const TextSpan(text: '. Scan results are advisory only.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
