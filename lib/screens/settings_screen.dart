import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/user_profile.dart';
import '../providers/meal_provider.dart';
import '../services/user_profile_service.dart';
import 'profile_setup_screen.dart';
import 'privacy_policy_screen.dart';
// import 'purchase_screen.dart'; // HIDDEN: purchase screen disabled

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  UserProfile? _profile;
  bool _loading = true;
  int _retentionDays = 30;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final svc = UserProfileService();
    final p = await svc.loadProfile();
    final days = await svc.getStorageRetentionDays();
    if (mounted) {
      setState(() {
        _profile = p;
        _retentionDays = days;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50)))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // ── Profile card ─────────────────────────────────────────────
                if (_profile != null) ...[
                  _SectionHeader('My Profile'),
                  const SizedBox(height: 12),
                  _ProfileCard(profile: _profile!),
                  const SizedBox(height: 8),
                  _ActionTile(
                    icon: Icons.edit_outlined,
                    label: 'Edit Profile & Recalculate Nutrition',
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const ProfileSetupScreen(isEditing: true),
                        ),
                      );
                      _load();
                    },
                  ),

                  const SizedBox(height: 24),
                ],

                // ── Nutrition targets ─────────────────────────────────────────
                if (_profile != null) ...[
                  _SectionHeader('Daily Nutrition Targets'),
                  const SizedBox(height: 12),
                  _NutritionTargetsCard(
                    targets: _profile!.targets,
                    explanation: _profile!.aiExplanation,
                    sourceUrls: _profile!.sourceUrls.isNotEmpty
                        ? _profile!.sourceUrls
                        : const ['https://pubmed.ncbi.nlm.nih.gov/2305711/'],
                    onSave: (targets) async {
                      final updated = _profile!.copyWith(targets: targets);
                      await UserProfileService().saveProfile(updated);
                      if (mounted) {
                        context.read<MealProvider>().refreshTargets();
                        setState(() => _profile = updated);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Nutrition targets saved!')),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                ],

                // ── Storage ──────────────────────────────────────────────────
                _SectionHeader('Storage'),
                const SizedBox(height: 12),
                _StorageRetentionCard(
                  days: _retentionDays,
                  onChanged: (days) async {
                    await UserProfileService().setStorageRetentionDays(days);
                    if (mounted) setState(() => _retentionDays = days);
                  },
                  onCleanNow: () async {
                    await context
                        .read<MealProvider>()
                        .runStorageCleanup(_retentionDays);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Old images cleaned up.')),
                      );
                    }
                  },
                ),
                const SizedBox(height: 24),

                // ── Pro upgrade (HIDDEN: purchase screen disabled) ────────────
                // _SectionHeader('Subscription'),
                // const SizedBox(height: 12),
                // _ActionTile(
                //   icon: Icons.star_outline_rounded,
                //   label: 'Upgrade to Pro',
                //   onTap: () => Navigator.push(
                //     context,
                //     MaterialPageRoute(
                //       builder: (_) => const PurchaseScreen(),
                //     ),
                //   ),
                // ),
                // const SizedBox(height: 24),

                // ── Legal ────────────────────────────────────────────────────
                _SectionHeader('Legal'),
                const SizedBox(height: 12),
                _ActionTile(
                  icon: Icons.gavel_outlined,
                  label: 'Terms & Conditions',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const PrivacyPolicyScreen(isFirstLaunch: false),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── About ─────────────────────────────────────────────────────
                _SectionHeader('About'),
                const SizedBox(height: 12),
                _InfoTile(
                  icon: Icons.eco,
                  title: 'BiteWise',
                  subtitle: 'Version 1.0.0',
                ),
                _InfoTile(
                  icon: Icons.lock_outline,
                  title: 'Privacy',
                  subtitle:
                      'All meal photos and data are stored locally on your device.',
                ),
                _InfoTile(
                  icon: Icons.cloud_outlined,
                  title: 'AI Service',
                  subtitle:
                      'Powered by Claude via a secure cloud backend. No API key required.',
                ),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile card
// ─────────────────────────────────────────────────────────────────────────────

String _formatHeight(UserProfile profile) {
  if (profile.unitSystem == 'imperial') {
    final totalInches = profile.heightCm / 2.54;
    final ft  = totalInches ~/ 12;
    final ins = (totalInches % 12).round();
    return "$ft' $ins\"";
  }
  return '${profile.heightCm.round()} cm';
}

String _formatWeight(UserProfile profile) {
  if (profile.unitSystem == 'imperial') {
    return '${(profile.weightKg * 2.205).round()} lbs';
  }
  return '${profile.weightKg.round()} kg';
}

class _ProfileCard extends StatelessWidget {
  final UserProfile profile;
  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final bmi =
        profile.weightKg / ((profile.heightCm / 100) * (profile.heightCm / 100));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor:
                    const Color(0xFF4CAF50).withOpacity(0.15),
                child: Text(
                  profile.name.isNotEmpty
                      ? profile.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Color(0xFF4CAF50),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${profile.age} yrs',
                      style: const TextStyle(
                          color: Color(0xFF888888), fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        profile.dietChoiceLabel,
                        style: const TextStyle(
                          color: Color(0xFF4CAF50),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _ProfileStat('Height', _formatHeight(profile)),
              _ProfileStat('Weight', _formatWeight(profile)),
              _ProfileStat('BMI', bmi.toStringAsFixed(1)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.directions_run,
                  color: Color(0xFF888888), size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  profile.activityLabel,
                  style: const TextStyle(
                      color: Color(0xFF666666), fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;
  const _ProfileStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
              color: Color(0xFFAAAAAA), fontSize: 11),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Nutrition targets card (inline edit)
// ─────────────────────────────────────────────────────────────────────────────

class _NutritionTargetsCard extends StatefulWidget {
  final NutritionTargets targets;
  final String explanation;
  final List<String> sourceUrls;
  final Future<void> Function(NutritionTargets) onSave;

  const _NutritionTargetsCard({
    required this.targets,
    required this.explanation,
    required this.sourceUrls,
    required this.onSave,
  });

  @override
  State<_NutritionTargetsCard> createState() => _NutritionTargetsCardState();
}

class _NutritionTargetsCardState extends State<_NutritionTargetsCard> {
  bool _editing = false;
  bool _saving = false;

  late TextEditingController _cal, _prot, _carb, _fat, _fib;

  @override
  void initState() {
    super.initState();
    _resetControllers();
  }

  @override
  void didUpdateWidget(_NutritionTargetsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targets != widget.targets) {
      _resetControllers();
    }
  }

  void _resetControllers() {
    final t = widget.targets;
    _cal = TextEditingController(text: t.calories.round().toString());
    _prot = TextEditingController(text: t.protein.round().toString());
    _carb = TextEditingController(text: t.carbs.round().toString());
    _fat = TextEditingController(text: t.fat.round().toString());
    _fib = TextEditingController(text: t.fiber.round().toString());
  }

  @override
  void dispose() {
    _cal.dispose(); _prot.dispose(); _carb.dispose();
    _fat.dispose(); _fib.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final targets = NutritionTargets(
      calories: double.tryParse(_cal.text) ?? widget.targets.calories,
      protein: double.tryParse(_prot.text) ?? widget.targets.protein,
      carbs: double.tryParse(_carb.text) ?? widget.targets.carbs,
      fat: double.tryParse(_fat.text) ?? widget.targets.fat,
      fiber: double.tryParse(_fib.text) ?? widget.targets.fiber,
    );
    await widget.onSave(targets);
    if (mounted) setState(() { _editing = false; _saving = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI explanation
          if (widget.explanation.isNotEmpty && !_editing) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome,
                      color: Color(0xFF4CAF50), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.explanation,
                      style: const TextStyle(
                        color: Color(0xFF2E7D32),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Source citation links
          if (widget.sourceUrls.isNotEmpty && !_editing) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.menu_book_outlined,
                          size: 13, color: Color(0xFF888888)),
                      SizedBox(width: 5),
                      Text(
                        'SOURCES',
                        style: TextStyle(
                          color: Color(0xFF888888),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...widget.sourceUrls.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final url = entry.value;
                    return Padding(
                      padding: EdgeInsets.only(
                          top: idx == 0 ? 0 : 6),
                      child: GestureDetector(
                        onTap: () => launchUrl(
                          Uri.parse(url),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.open_in_new,
                                size: 11, color: Color(0xFF4CAF50)),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                url,
                                style: const TextStyle(
                                  color: Color(0xFF4CAF50),
                                  fontSize: 11,
                                  decoration: TextDecoration.underline,
                                  decorationColor: Color(0xFF4CAF50),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Macro rows
          _MacroRow(label: 'Calories', unit: 'kcal', icon: Icons.local_fire_department, color: const Color(0xFF4CAF50), ctrl: _cal, editing: _editing),
          _MacroRow(label: 'Protein', unit: 'g', icon: Icons.fitness_center, color: const Color(0xFF2196F3), ctrl: _prot, editing: _editing),
          _MacroRow(label: 'Net Carbs', unit: 'g', icon: Icons.grain, color: const Color(0xFFFF9800), ctrl: _carb, editing: _editing),
          _MacroRow(label: 'Fat', unit: 'g', icon: Icons.opacity, color: const Color(0xFFE91E63), ctrl: _fat, editing: _editing),
          _MacroRow(label: 'Fiber', unit: 'g', icon: Icons.eco, color: const Color(0xFF9C27B0), ctrl: _fib, editing: _editing),

          const SizedBox(height: 4),

          // Edit / Save row
          if (_editing)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _editing = false;
                      _resetControllers();
                    }),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF888888),
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Save'),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _editing = true),
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Adjust Manually'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF4CAF50),
                  side: const BorderSide(color: Color(0xFF4CAF50)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: Color(0xFF4CAF50),
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF4CAF50), size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        color: Color(0xFF888888), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  final String label;
  final String unit;
  final IconData icon;
  final Color color;
  final TextEditingController ctrl;
  final bool editing;

  const _MacroRow({
    required this.label,
    required this.unit,
    required this.icon,
    required this.color,
    required this.ctrl,
    required this.editing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF555555), fontSize: 13),
            ),
          ),
          if (editing)
            SizedBox(
              width: 90,
              child: TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: color, width: 1.5),
                  ),
                  suffixText: unit,
                  suffixStyle: TextStyle(
                    color: color.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.only(bottom: 4),
                  fillColor: Colors.transparent,
                ),
              ),
            )
          else
            Text(
              '${ctrl.text} $unit',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Storage retention card
// ─────────────────────────────────────────────────────────────────────────────

class _StorageRetentionCard extends StatelessWidget {
  final int days;
  final ValueChanged<int> onChanged;
  final VoidCallback onCleanNow;

  const _StorageRetentionCard({
    required this.days,
    required this.onChanged,
    required this.onCleanNow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storage_outlined,
                  color: Color(0xFF4CAF50), size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Keep Images for',
                  style: TextStyle(
                    color: Color(0xFF1A1A1A),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$days days',
                  style: const TextStyle(
                    color: Color(0xFF4CAF50),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Images from meals older than this will be automatically removed to save storage space.',
            style: TextStyle(color: Color(0xFF888888), fontSize: 12, height: 1.4),
          ),
          Slider(
            value: days.toDouble(),
            min: 7,
            max: 90,
            divisions: 83,
            activeColor: const Color(0xFF4CAF50),
            inactiveColor: const Color(0xFFE0E0E0),
            onChanged: (v) => onChanged(v.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('7 days', style: TextStyle(color: Color(0xFFAAAAAA), fontSize: 11)),
              Text('90 days', style: TextStyle(color: Color(0xFFAAAAAA), fontSize: 11)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onCleanNow,
              icon: const Icon(Icons.cleaning_services_outlined, size: 16),
              label: const Text('Clean Up Now'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF4CAF50),
                side: const BorderSide(color: Color(0xFF4CAF50)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF4CAF50), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.chevron_right,
                color: Color(0xFFCCCCCC), size: 20),
          ],
        ),
      ),
    );
  }
}
