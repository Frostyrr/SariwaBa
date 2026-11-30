/// Privacy Notice and Terms of Service shown in-app.
///
/// Prepared with the Philippine Data Privacy Act of 2012 (RA 10173) in mind.
/// Update [legalVersion] and the effective date whenever the text changes.
library;

const String legalVersion = '1.0';
const String legalEffectiveDate = 'December 1, 2026';
const String legalContactEmail = 'sariwaba.team@gmail.com';

class LegalSection {
  final String heading;
  final String body;
  const LegalSection(this.heading, this.body);
}

const List<LegalSection> privacyNoticeSections = [
  LegalSection(
    'Who we are',
    'SariwaBa is a student capstone project that estimates the freshness of '
        'Tilapia from photos of the eye or gills. The SariwaBa team is the '
        'personal information controller for data processed through the web '
        'and Android apps. Contact: $legalContactEmail.',
  ),
  LegalSection(
    'What we collect',
    '• Google account details when you sign in: name, email address, profile '
        'photo and Google account ID.\n'
        '• Fish photos you upload or capture, and the resulting freshness '
        'label, confidence score and date (scan history).\n'
        '• Security and service logs: IP address, device/browser type, sign-in '
        'attempts, and anonymous classification statistics (e.g. processing '
        'time, rejection reason).\n'
        '• Guest mode: photos are analysed and not stored on our servers; '
        'recent results are kept only on your device or browser.',
  ),
  LegalSection(
    'Why we use it',
    '• To create and secure your account and keep you signed in.\n'
        '• To analyse your photos and show your scan history.\n'
        '• To detect abuse, investigate suspicious sign-ins and keep the '
        'service running.\n'
        '• To produce aggregated, non-identifying statistics for research and '
        'system evaluation.\n'
        'We rely on your consent and on what is needed to provide the service '
        'you request. We do not sell your data or use it for advertising.',
  ),
  LegalSection(
    'Camera and photos',
    'The app asks for camera and photo access only so you can take or choose '
        'a fish photo to scan. Please photograph only the fish; avoid faces, '
        'documents or other personal information in the frame.',
  ),
  LegalSection(
    'Sharing',
    'We share data only with service providers needed to run SariwaBa: Google '
        '(sign-in) and our hosting provider. Data may be disclosed if required '
        'by law.',
  ),
  LegalSection(
    'Retention',
    'Scan photos and history are kept until you delete them or delete your '
        'account. Security logs are kept for a limited period for audit '
        'purposes. When you delete your account, your profile, scan history '
        'and stored photos are permanently removed.',
  ),
  LegalSection(
    'Your rights',
    'Under RA 10173 you may be informed, access, correct, object, erase or '
        'block your data, request a copy (data portability), and lodge a '
        'complaint with the National Privacy Commission (privacy.gov.ph). '
        'You can delete individual scans, clear your history, export to CSV, '
        'or permanently delete your account from Account Settings, or email '
        'us at $legalContactEmail.',
  ),
  LegalSection(
    'Security',
    'We use encrypted token storage on mobile, short-lived access tokens, '
        'access controls on scan records, rate limiting and audit logging. No '
        'system is perfectly secure; we will notify affected users and the '
        'National Privacy Commission of any personal data breach as required '
        'by law.',
  ),
  LegalSection(
    'Changes',
    'We may update this notice. The version and effective date above will '
        'change, and significant changes will be shown in the app.',
  ),
];

const List<LegalSection> termsOfServiceSections = [
  LegalSection(
    'Acceptance',
    'By signing in or continuing as a guest, you agree to these Terms and '
        'acknowledge the Privacy Notice. If you do not agree, please do not '
        'use SariwaBa.',
  ),
  LegalSection(
    'Advisory results only',
    'SariwaBa provides an automated, preliminary estimate of Tilapia '
        'freshness. Results can be wrong and are NOT a food-safety '
        'certification, laboratory test or official inspection. Always use '
        'your own judgement (smell, texture, storage) and follow food-safety '
        'guidance before buying, selling or eating fish.',
  ),
  LegalSection(
    'Your account',
    'You sign in with your Google account and are responsible for activity '
        'on it. Administrators may suspend accounts that violate these Terms.',
  ),
  LegalSection(
    'Acceptable use',
    'Do not upload unlawful or unrelated content, attempt to access other '
        'users\' data, overload or reverse-engineer the service, automate '
        'requests, or misrepresent SariwaBa results as official certification.',
  ),
  LegalSection(
    'Your photos',
    'You keep ownership of photos you upload. You allow SariwaBa to store and '
        'process them only to provide the service to you. We will not use your '
        'photos to train models without separate permission.',
  ),
  LegalSection(
    'Android app',
    'Install the Android app only from official SariwaBa download links.',
  ),
  LegalSection(
    'No warranty; limitation of liability',
    'SariwaBa is provided "as is" as an academic project, without warranties '
        'of accuracy or availability. To the extent allowed by law, the team is '
        'not liable for losses arising from reliance on scan results or from '
        'service interruptions.',
  ),
  LegalSection(
    'Governing law and contact',
    'These Terms are governed by the laws of the Republic of the Philippines. '
        'Questions: $legalContactEmail.',
  ),
];
