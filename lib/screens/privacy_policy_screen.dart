import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/user_profile_service.dart';
import 'onboarding_screen.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  /// [isFirstLaunch] true  → first-use gate: must scroll & accept to proceed.
  /// [isFirstLaunch] false → read-only view from Settings: no accept footer.
  final bool isFirstLaunch;

  const PrivacyPolicyScreen({super.key, required this.isFirstLaunch});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  // First-launch gate state
  bool _agreed = false;
  bool _saving = false;
  bool _scrolledToBottom = false;

  // Read-only view state
  DateTime? _acceptedAt;

  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.isFirstLaunch) {
      _scrollCtrl.addListener(_onScroll);
    } else {
      _loadAcceptedAt();
    }
  }

  Future<void> _loadAcceptedAt() async {
    final dt = await UserProfileService().getPrivacyAcceptedAt();
    if (mounted) setState(() => _acceptedAt = dt);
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
        pageBuilder: (_, __, ___) => const OnboardingScreen(),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Agreement Required',
          style: TextStyle(
              color: Color(0xFF1A1A1A),
              fontWeight: FontWeight.bold,
              fontSize: 17),
        ),
        content: const Text(
          'You must accept the Terms & Conditions to use BiteWise. '
          'If you do not agree, please close the app.\n\n'
          'Your data is stored locally on your device and is only '
          'shared with our AI backend to analyse your meals and '
          'calculate your personalised nutrition plan.',
          style: TextStyle(color: Color(0xFF555555), fontSize: 14, height: 1.5),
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
              child: const Text('Review Terms'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── Read-only view (opened from Settings) ─────────────────────────────
    if (!widget.isFirstLaunch) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('Terms & Conditions'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1A1A1A),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF4CAF50)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: const _PolicyBody(),
              ),
            ),
            _AcceptedBanner(acceptedAt: _acceptedAt),
          ],
        ),
      );
    }

    // ── First-launch gate ─────────────────────────────────────────────────
    final canAccept = _agreed && _scrolledToBottom;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _Header(),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _scrolledToBottom
                ? const SizedBox.shrink()
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    color: const Color(0xFFFFF8E1),
                    child: const Row(
                      children: [
                        Icon(Icons.arrow_downward_rounded,
                            size: 16, color: Color(0xFF8D6E00)),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Scroll to the bottom to unlock the Accept button.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF8D6E00),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: const _PolicyBody(),
              ),
            ),
          ),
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
                Icon(Icons.eco_outlined, color: Colors.white, size: 16),
                SizedBox(width: 6),
                Text(
                  'BiteWise',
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
            'Terms & Conditions',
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
                    'Your profile and meal diary are stored only on your device. '
                    'Data is sent to AI solely for analysis and is never '
                    'retained on any server.',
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
// Document body
// ─────────────────────────────────────────────────────────────────────────────

class _PolicyBody extends StatelessWidget {
  const _PolicyBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [

        // ── Data at a Glance ───────────────────────────────────────────
        _DataSummaryBox(),
        SizedBox(height: 24),

        // ── Part A — Terms of Use ──────────────────────────────────────
        _PartHeader(label: 'Part A — Terms of Use'),

        _Section(
          title: '1. Acceptance of Terms',
          body:
              'By downloading, installing, or using BiteWise ("the App"), '
              'you agree to be bound by these Terms & Conditions and our '
              'Privacy Policy (Part B). If you do not agree to all of these '
              'terms, do not use the App.',
        ),
        _Section(
          title: '2. Licence Grant',
          body:
              'OliTech AI Pty Ltd grants you a personal, non-exclusive, non-transferable, '
              'revocable licence to use the App on devices you own or control, '
              'solely for your personal, non-commercial purposes.',
        ),
        _Section(
          title: '3. Acceptable Use',
          body:
              'You agree not to:\n\n'
              '• Reverse-engineer, decompile, or disassemble the App.\n\n'
              '• Use the App to transmit harmful, offensive, or illegal content.\n\n'
              '• Attempt to gain unauthorised access to our backend services.\n\n'
              '• Resell or sublicence the App or its outputs.',
        ),
        _Section(
          title: '4. AI-Generated Content & Cited Sources',
          body:
              'The App uses artificial intelligence to analyse meal photos and '
              'estimate nutritional content. Personalised daily nutrition targets '
              'are calculated using the Mifflin-St Jeor BMR equation with standard '
              'TDEE activity multipliers, and macro ratios are drawn from '
              'peer-reviewed, publicly available literature specific to your stated '
              'keto goal (e.g. StatPearls: Ketogenic Diet — '
              'ncbi.nlm.nih.gov/books/NBK537084, Volek et al. for athletic '
              'performance, Johns Hopkins Medicine for therapeutic use). The exact '
              'source cited for your profile\'s calculation is shown as a tappable '
              'link in Settings › Daily Nutrition Targets.\n\n'
              'All AI outputs are approximate and for informational purposes only. '
              'They are not a substitute for advice from a qualified dietitian, '
              'nutritionist, or medical professional. You are solely responsible '
              'for any dietary decisions you make based on information provided '
              'by the App.',
        ),
        _Section(
          title: '5. Intellectual Property',
          body:
              'All content, design, code, trademarks, and materials in the App '
              'are owned by or licenced to OliTech AI Pty Ltd and are protected by '
              'applicable intellectual property laws. You may not copy, '
              'reproduce, or create derivative works without our express '
              'written permission.',
        ),
        _Section(
          title: '6. Disclaimers',
          body:
              'The App is provided "as is" and "as available" without warranties '
              'of any kind, express or implied, including fitness for a '
              'particular purpose. We do not warrant that the App will be '
              'uninterrupted, error-free, or that results will be accurate.\n\n'
              'To the maximum extent permitted by law, OliTech AI Pty Ltd shall not be '
              'liable for any indirect, incidental, special, or consequential '
              'damages arising from your use of the App.',
        ),
        _Section(
          title: '7. Changes to These Terms',
          body:
              'We may update these Terms from time to time. We will notify you '
              'of material changes by requiring you to re-accept before '
              'continuing to use the App. Continued use after any update '
              'constitutes acceptance of the revised Terms.',
        ),

        // ── Part B — Privacy Policy ────────────────────────────────────
        _PartHeader(label: 'Part B — Privacy Policy'),

        _Section(
          title: '8. Who We Are',
          body:
              'BiteWise is developed and operated by OliTech AI Pty Ltd. This Privacy '
              'Policy describes how we handle your information when you use '
              'the App on your mobile device.',
        ),
        _Section(
          title: '9. Information We Collect',
          body:
              'We collect only the minimum necessary to provide our services:\n\n'
              '• Personal profile data you voluntarily enter — your first name, '
              'age, height, weight, activity level, and diet goal. This'
              'data is stored exclusively on your device and is sent to our AI '
              'backend solely to calculate your personalised nutrition targets. '
              'It is never retained on our servers after the response is '
              'returned.\n\n'
              '• Meal photographs you capture or select from your photo library. '
              'Photos are stored locally on your device. If you choose to use '
              'AI description, the image is transmitted to our backend for '
              'analysis and immediately discarded — it is not stored on any '
              'server.\n\n'
              '• Meal descriptions and nutrition data you log. These are stored '
              'entirely on your device in a local database and are never '
              'transmitted to any server.\n\n'
              'We do not collect your location, contacts, browsing history, '
              'advertising identifiers, or any other device data.',
        ),
        _Section(
          title: '10. How We Use Your Information',
          body:
              '• AI meal photo analysis: When you add a meal photo and request '
              'AI analysis, the image is securely transmitted (TLS/HTTPS) to '
              'our cloud backend. The AI generates a text description '
              'and the image is immediately discarded from the server. Neither '
              'the image nor the description is stored on our infrastructure.\n\n'
              '• AI nutrition estimation: When you request nutrition data, only '
              'the text description of the meal is sent to our backend. The '
              'resulting nutrition values are returned to your device and stored '
              'locally. No meal data is retained on our servers.\n\n'
              '• Personalised nutrition calculation: When you set up or update '
              'your profile, your measurements and goals are sent to the backend '
              'to calculate recommended daily targets. This data is processed '
              'in real time and discarded immediately — nothing is written to '
              'any server-side database.\n\n'
              '• Local storage only: All meal logs, photos, descriptions, and '
              'nutrition values are stored in a local SQLite database on your '
              'device. We have no access to this data and do not sync it to '
              'any server.',
        ),
        _Section(
          title: '11. Data Storage and Security',
          body:
              '• On-device only: Your complete meal diary — including photos, '
              'descriptions, nutrition history, and profile — resides exclusively '
              'on your device. Deleting the App removes all locally stored data.\n\n'
              '• In-transit encryption: All data sent to our backend is '
              'encrypted using TLS 1.2+ (HTTPS). We never send data over '
              'unencrypted connections.\n\n'
              '• No server-side database: Our backend is a stateless Cloud Run '
              'function. We operate no database of user profiles, meal records, '
              'or photos. Each request is processed and the data is discarded '
              'when the response is sent.\n\n'
              '• Infrastructure logs: Google Cloud Run may retain standard '
              'infrastructure logs — IP address, request timestamp, and HTTP '
              'status code — for up to 30 days for operational purposes. These '
              'logs do not contain your profile or meal data.',
        ),
        _Section(
          title: '12. Third-Party Services',
          body:
              'We use the following third-party services to operate the App:\n\n'
              '• Anthropic (Claude AI): Our backend passes meal photos and '
              'descriptions to the Anthropic API to generate descriptions and '
              'nutrition estimates. Anthropic explicitly does not use API '
              'request data to train its models. Anthropic may retain API '
              'inputs and outputs for up to 30 days solely for trust-and-safety '
              'monitoring, after which they are deleted. Your personal profile '
              'is never sent to Anthropic. For full details, see '
              'anthropic.com/privacy.\n\n'
              '• Google Cloud Run: Our API is hosted on Google Cloud Platform. '
              'Google may process request metadata per the Google Cloud '
              'Privacy Notice (cloud.google.com/terms/cloud-privacy-notice).\n\n'
              'We do not integrate any advertising networks, analytics SDKs, '
              'crash-reporting tools, or social media trackers.',
        ),
        _Section(
          title: '13. Data Sharing',
          body:
              'We do not sell, rent, or trade your personal information to any '
              'third party, ever.\n\n'
              'The only data transmission that occurs is:\n\n'
              '• Meal photos → AI backend (to generate a description) — '
              'photo discarded immediately after.\n\n'
              '• Meal description → AI backend (to estimate nutrition values) — '
              'description discarded immediately after.\n\n'
              '• Profile measurements → AI backend (to calculate your targets) — '
              'measurements discarded immediately after.\n\n'
              'Your complete meal diary, all logged meals, photos stored on '
              'your device, and all nutrition history are never transmitted '
              'anywhere. No data is shared for advertising, analytics, or '
              'profiling purposes.',
        ),
        _Section(
          title: '14. Your Rights and Choices',
          body:
              '• Access and portability: All data the App holds is stored on '
              'your device in a local SQLite database. You have full access to '
              'this data at any time.\n\n'
              '• Deletion: You can delete individual meals within the App. To '
              'delete all data, uninstall the App or clear its data in your '
              'device\'s Settings → Apps menu.\n\n'
              '• Permissions: The App requests access to your camera and photo '
              'library to add meal photos. You may revoke these permissions at '
              'any time in your device\'s privacy settings; the core diary '
              'functionality will continue to work for manually entered meals.\n\n'
              '• Opt out of AI analysis: You can log meals without triggering '
              'AI analysis by not adding photos or by not tapping '
              '"Fetch Nutrition with AI" on the meal detail screen.',
        ),
        _Section(
          title: '15. Children\'s Privacy',
          body:
              'BiteWise is not directed to children under the age of 13. '
              'We do not knowingly collect personal information from children. '
              'If you believe a child has provided us with information, please '
              'contact us and we will promptly address the issue.',
        ),
        _Section(
          title: '16. AI Request Limits',
          body:
              'To ensure fair access and service stability, each user is limited '
              'to 200 AI-powered requests (meal description, nutrition analysis, '
              'or profile calculation) within any rolling 24-hour period. '
              'If this limit is reached, a message will appear and further AI '
              'requests will be blocked until the 24-hour window resets.\n\n'
              'Request timestamps used to enforce this limit are stored locally '
              'on your device. Log entries older than 72 hours are automatically '
              'deleted from your device storage to minimise space usage. '
              'No request metadata is transmitted to or stored on our servers.',
        ),
        _Section(
          title: '17. Contact Us',
          body:
              'If you have any questions, concerns, or requests regarding these '
              'Terms or the data we process, please contact us:\n\n'
              'OliTech AI Pty Ltd — BiteWise Support\n'
              'Email: support@olitech.org\n\n'
              'We aim to respond to all enquiries within 5 business days.',
        ),

        SizedBox(height: 8),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Part header
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// Data at a Glance summary box
// ─────────────────────────────────────────────────────────────────────────────

class _DataSummaryBox extends StatelessWidget {
  const _DataSummaryBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8F1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_user_outlined,
                  color: Color(0xFF2E7D32), size: 18),
              SizedBox(width: 8),
              Text(
                'Your Data — At a Glance',
                style: TextStyle(
                  color: Color(0xFF1B5E20),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: Icons.smartphone_outlined,
            text: 'Your profile & all meal data are stored '
                'only on your device — nowhere else.',
          ),
          _SummaryRow(
            icon: Icons.send_outlined,
            text: 'Data is sent to AI only when you request '
                'analysis (photo description or nutrition).',
          ),
          _SummaryRow(
            icon: Icons.delete_sweep_outlined,
            text: 'AI processes your data transiently — '
                'it is discarded immediately after responding.',
          ),
          _SummaryRow(
            icon: Icons.model_training_outlined,
            text: 'Anthropic (Claude AI) does not use your '
                'data to train its models.',
          ),
          _SummaryRow(
            icon: Icons.block_outlined,
            text: 'We never sell, share, or use your data '
                'for advertising or profiling.',
            last: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool last;

  const _SummaryRow({
    required this.icon,
    required this.text,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF4CAF50), size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF2E4A2E),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Part header
// ─────────────────────────────────────────────────────────────────────────────

class _PartHeader extends StatelessWidget {
  final String label;
  const _PartHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF4CAF50).withOpacity(0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.2)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF2E7D32),
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.3,
          ),
        ),
      ),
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
                    'Scroll to read the full terms',
                    style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  ),
                ],
              ),
            ),

          // Checkbox row
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: scrolledToBottom ? () => onToggle(!agreed) : null,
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
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                                text: 'I have read and agree to the '),
                            TextSpan(
                              text: 'Terms & Conditions',
                              style: TextStyle(
                                color: Color(0xFF4CAF50),
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: Color(0xFF4CAF50),
                              ),
                            ),
                            TextSpan(
                                text: ' and Privacy Policy included above.'),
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

// ─────────────────────────────────────────────────────────────────────────────
// Accepted banner (read-only / settings view)
// ─────────────────────────────────────────────────────────────────────────────

class _AcceptedBanner extends StatelessWidget {
  final DateTime? acceptedAt;

  const _AcceptedBanner({required this.acceptedAt});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final label = acceptedAt != null
        ? DateFormat("d MMM yyyy 'at' h:mm a").format(acceptedAt!.toLocal())
        : 'Previously accepted';

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'You accepted these terms',
                style: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
