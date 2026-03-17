import 'package:flutter/material.dart';
import '../services/user_profile_service.dart';
import 'onboarding_screen.dart';
import 'home_screen.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  /// When [isFirstLaunch] is true the "Accept" button navigates to the
  /// onboarding flow; otherwise it goes straight to HomeScreen.
  final bool isFirstLaunch;

  const PrivacyPolicyScreen({super.key, required this.isFirstLaunch});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  bool _agreed = false;
  bool _saving = false;
  final _scrollCtrl = ScrollController();
  bool _scrolledToBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrolledToBottom) return;
    final pos = _scrollCtrl.position;
    // Consider "read" once within 120 px of the bottom
    if (pos.pixels >= pos.maxScrollExtent - 120) {
      setState(() => _scrolledToBottom = true);
    }
  }

  Future<void> _accept() async {
    if (!_agreed || _saving) return;
    setState(() => _saving = true);
    await UserProfileService().markPrivacyAccepted();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => widget.isFirstLaunch
            ? const OnboardingScreen()
            : const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  Future<void> _decline() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Privacy Policy Required',
          style: TextStyle(
              color: Color(0xFF1A1A1A),
              fontWeight: FontWeight.bold,
              fontSize: 17),
        ),
        content: const Text(
          'You must accept the Privacy Policy to use Keto Diary. '
          'If you do not agree, please close the app.\n\n'
          'Your data is stored locally on your device and is only '
          'shared with our AI backend to analyse your meals and '
          'calculate your personalised nutrition plan.',
          style: TextStyle(
              color: Color(0xFF555555), fontSize: 14, height: 1.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Review Policy'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canAccept = _agreed && _scrolledToBottom;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────────
          _Header(),

          // ── Scrollable policy body ───────────────────────────────────────
          Expanded(
            child: NotificationListener<ScrollNotification>(
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: const _PolicyBody(),
              ),
            ),
          ),

          // ── Sticky accept footer ─────────────────────────────────────────
          _AcceptFooter(
            agreed: _agreed,
            canAccept: canAccept,
            scrolledToBottom: _scrolledToBottom,
            saving: _saving,
            onToggle: (v) => setState(() => _agreed = v ?? false),
            onAccept: _accept,
            onDecline: _decline,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, top + 20, 24, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B5E20), Color(0xFF388E3C), Color(0xFF66BB6A)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // App logo pill
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🥑', style: TextStyle(fontSize: 16)),
                SizedBox(width: 6),
                Text(
                  'Keto Diary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Privacy Policy',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Last updated: 17 March 2026',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, color: Colors.white, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your meal data stays on your device. '
                    'Only meal photos and your profile are shared with '
                    'our AI service to power analysis and nutrition targets.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Policy body
// ─────────────────────────────────────────────────────────────────────────────

class _PolicyBody extends StatelessWidget {
  const _PolicyBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        _Section(
          title: '1. Who We Are',
          body:
              'Keto Diary ("we", "our", or "the app") is a personal nutrition '
              'tracking application. This Privacy Policy describes how we handle '
              'your information when you use the app on your mobile device.',
        ),
        _Section(
          title: '2. Information We Collect',
          body:
              'We collect only what is necessary to provide our services:\n\n'
              '• Personal profile data you voluntarily enter — your first name, '
              'age, gender, height, weight, activity level, and keto goal. This '
              'is used solely to calculate your personalised daily nutrition '
              'targets.\n\n'
              '• Meal photographs you capture or select from your photo library. '
              'These images are sent to our AI backend to generate a written '
              'description and estimate nutritional content.\n\n'
              '• Meal descriptions and timestamps you log. These are stored '
              'entirely on your device and are never transmitted unless you '
              'explicitly request a nutrition analysis.\n\n'
              'We do not collect your location, contacts, browsing history, '
              'advertising identifiers, or any other device data.',
        ),
        _Section(
          title: '3. How We Use Your Information',
          body:
              '• AI meal analysis: When you add a meal photo, the image is '
              'securely transmitted to our cloud backend — hosted on Google '
              'Cloud Run in the Singapore (asia-southeast1) region — where an '
              'AI model generates a meal description and nutritional estimates. '
              'The image and results are not stored on our servers after the '
              'response is returned.\n\n'
              '• Personalised nutrition calculation: When you set up your '
              'profile, your body measurements and goal are sent to the same '
              'backend to calculate recommended daily macronutrient targets. '
              'This data is processed transiently and not retained.\n\n'
              '• Local storage: All meal logs, photos, and nutrition data are '
              'stored in a local SQLite database and file system on your device. '
              'We do not sync or upload this data to any server.',
        ),
        _Section(
          title: '4. Data Storage and Security',
          body:
              '• On-device storage: Your meal diary, photos, and profile '
              'settings reside exclusively on your device. Deleting the app '
              'removes all locally stored data.\n\n'
              '• In-transit security: All data transmitted to our backend is '
              'encrypted using TLS (HTTPS). We do not send data over unencrypted '
              'connections.\n\n'
              '• Backend retention: Our cloud function processes requests in '
              'real time. We do not maintain a database of user profiles, meal '
              'photographs, or query results. Request logs (IP address, '
              'timestamp, HTTP status) may be retained for up to 30 days by '
              'Google Cloud for operational purposes.',
        ),
        _Section(
          title: '5. Third-Party Services',
          body:
              'We use the following third-party services to operate the app:\n\n'
              '• Anthropic (Claude AI): Our backend uses the Anthropic API to '
              'analyse meal photos and generate nutrition targets. Data sent to '
              'Anthropic is subject to Anthropic\'s Privacy Policy '
              '(anthropic.com/privacy). Anthropic does not use API data to '
              'train its models by default.\n\n'
              '• Google Cloud Run: Our backend API is hosted on Google Cloud '
              'Platform. Google may process request metadata in accordance with '
              'the Google Cloud Privacy Notice (cloud.google.com/terms/cloud-'
              'privacy-notice).\n\n'
              'We do not integrate any advertising networks, analytics SDKs, '
              'crash-reporting tools, or social media trackers.',
        ),
        _Section(
          title: '6. Data Sharing',
          body:
              'We do not sell, rent, or trade your personal information to any '
              'third party, ever.\n\n'
              'We share data only as described in Section 5 — specifically, '
              'sending meal images and profile measurements to our AI backend '
              'for the sole purpose of generating the analysis you requested. '
              'No data is shared for advertising or profiling purposes.',
        ),
        _Section(
          title: '7. Your Rights and Choices',
          body:
              '• Access and portability: All data the app holds is stored on '
              'your device in a local SQLite database. You have full access to '
              'this data at any time.\n\n'
              '• Deletion: You can delete individual meals within the app. To '
              'delete all data, uninstall the app or clear its data in your '
              'device\'s Settings → Apps menu.\n\n'
              '• Permissions: The app requests access to your camera and photo '
              'library to add meal photos. You may revoke these permissions at '
              'any time in your device\'s privacy settings; the core diary '
              'functionality will continue to work for manually entered meals.\n\n'
              '• Opt out of AI analysis: You can use the app to log meals '
              'without triggering AI analysis by not adding photos or by not '
              'tapping "Fetch Nutrition with AI" on the meal detail screen.',
        ),
        _Section(
          title: '8. Children\'s Privacy',
          body:
              'Keto Diary is not directed to children under the age of 13. '
              'We do not knowingly collect personal information from children. '
              'If you believe a child has provided us with information, please '
              'contact us and we will promptly address the issue.',
        ),
        _Section(
          title: '9. Changes to This Policy',
          body:
              'We may update this Privacy Policy from time to time. When we do, '
              'we will revise the "Last updated" date at the top of this page '
              'and, for material changes, require you to re-accept the policy '
              'before continuing to use the app. We encourage you to review '
              'this policy periodically.',
        ),
        _Section(
          title: '10. Contact Us',
          body:
              'If you have any questions, concerns, or requests regarding this '
              'Privacy Policy or the data we process, please contact us:\n\n'
              'Keto Diary Support\n'
              'Email: privacy@ketodiary.app\n\n'
              'We aim to respond to all enquiries within 5 business days.',
        ),
        SizedBox(height: 8),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section widget
// ─────────────────────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final String body;

  const _Section({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF1A1A1A),
              fontSize: 15,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(
              color: Color(0xFF555555),
              fontSize: 14,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 4),
          const Divider(color: Color(0xFFF0F0F0)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Accept footer
// ─────────────────────────────────────────────────────────────────────────────

class _AcceptFooter extends StatelessWidget {
  final bool agreed;
  final bool canAccept;
  final bool scrolledToBottom;
  final bool saving;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _AcceptFooter({
    required this.agreed,
    required this.canAccept,
    required this.scrolledToBottom,
    required this.saving,
    required this.onToggle,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottom + 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFEEEEEE)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Scroll hint
          if (!scrolledToBottom)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.keyboard_arrow_down,
                      color: Colors.grey[400], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    'Scroll to read the full policy',
                    style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 12),
                  ),
                ],
              ),
            ),

          // Checkbox row
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: scrolledToBottom
                ? () => onToggle(!agreed)
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: agreed,
                    onChanged: scrolledToBottom ? onToggle : null,
                    activeColor: const Color(0xFF4CAF50),
                    side: BorderSide(
                      color: scrolledToBottom
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFFCCCCCC),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                    materialTapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 13,
                            color: scrolledToBottom
                                ? const Color(0xFF333333)
                                : const Color(0xFFAAAAAA),
                            height: 1.45,
                          ),
                          children: const [
                            TextSpan(
                                text:
                                    'I have read and agree to the '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: TextStyle(
                                color: Color(0xFF4CAF50),
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: Color(0xFF4CAF50),
                              ),
                            ),
                            TextSpan(
                                text:
                                    '. I understand how my data is '
                                    'collected and used as described above.'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Accept button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canAccept ? onAccept : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                disabledBackgroundColor: const Color(0xFFDDDDDD),
                foregroundColor: Colors.white,
                disabledForegroundColor: const Color(0xFFAAAAAA),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13)),
                elevation: 0,
              ),
              child: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      'Accept & Continue',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
            ),
          ),

          const SizedBox(height: 10),

          // Decline link
          GestureDetector(
            onTap: onDecline,
            child: const Text(
              'Decline',
              style: TextStyle(
                color: Color(0xFFAAAAAA),
                fontSize: 13,
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFFAAAAAA),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
