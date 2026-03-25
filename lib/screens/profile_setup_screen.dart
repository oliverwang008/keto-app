import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../services/user_profile_service.dart';
import '../providers/meal_provider.dart';
import 'home_screen.dart';
// import 'purchase_screen.dart'; // HIDDEN: purchase screen disabled

class ProfileSetupScreen extends StatefulWidget {
  /// When [isEditing] is true the screen is opened from Settings to update
  /// an existing profile (skips onboarding completion flag).
  final bool isEditing;
  const ProfileSetupScreen({super.key, this.isEditing = false});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  int _step = 0; // 0 personal, 1 physical, 2 goals, 3 calculating, 4 review
  bool _forward = true; // tracks slide direction for AnimatedSwitcher

  // Step 0 – Personal
  final _nameCtrl = TextEditingController();
  int _age = 30;
  String _gender = 'Male';

  // Step 1 – Physical
  double _heightCm = 170;
  double _weightKg = 70;
  bool _imperialHeight = false;
  bool _imperialWeight = false;

  // Step 2 – Goals
  String _activity = kActivityLevels[1];
  String _purpose = kKetoPurposes[0];
  String _unitSystem = 'metric'; // auto-detected from locale, overridden on edit

  // Step 3/4 – Results
  bool _calculating = false;
  String _calcError = '';
  NutritionTargets? _aiTargets;
  String _aiExplanation = '';
  String _aiSourceUrl = '';
  // Editable copies of AI targets
  late TextEditingController _calCtrl,
      _protCtrl,
      _carbCtrl,
      _fatCtrl,
      _fibCtrl;

  @override
  void initState() {
    super.initState();
    _calCtrl = TextEditingController();
    _protCtrl = TextEditingController();
    _carbCtrl = TextEditingController();
    _fatCtrl = TextEditingController();
    _fibCtrl = TextEditingController();

    // Auto-detect unit system from device locale (US → imperial, else metric)
    final countryCode =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    _unitSystem = (countryCode == 'US') ? 'imperial' : 'metric';

    if (widget.isEditing) _loadExistingProfile();
  }

  Future<void> _loadExistingProfile() async {
    final profile = await UserProfileService().loadProfile();
    if (profile == null || !mounted) return;
    setState(() {
      _nameCtrl.text = profile.name;
      _age = profile.age;
      _gender = profile.gender;
      _heightCm = profile.heightCm;
      _weightKg = profile.weightKg;
      _activity = profile.activityLevel;
      _purpose = profile.ketoPurpose;
      _unitSystem = profile.unitSystem;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _calCtrl.dispose();
    _protCtrl.dispose();
    _carbCtrl.dispose();
    _fatCtrl.dispose();
    _fibCtrl.dispose();
    super.dispose();
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  void _next() {
    if (_step == 0 && _nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    if (_step == 2) {
      _forward = true;
      _calculate();
      return;
    }
    if (_step < 2) setState(() { _forward = true; _step++; });
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
      return;
    }
    if (_step == 3 || _step == 4) {
      setState(() {
        _forward = false;
        _step = 2;
        _calculating = false;
        _calcError = '';
      });
      return;
    }
    setState(() { _forward = false; _step--; });
  }

  Future<void> _calculate() async {
    setState(() {
      _forward = true;
      _step = 3;
      _calculating = true;
      _calcError = '';
      _aiTargets = null;
      _aiExplanation = '';
    });

    try {
      final data = await ApiService().calculateNutrition(
        name: _nameCtrl.text.trim(),
        age: _age,
        gender: _gender,
        heightCm: _heightCm,
        weightKg: _weightKg,
        activityLevel: _activity,
        ketoPurpose: _purpose,
      );

      final targets = NutritionTargets.fromJson(data);
      final explanation = data['explanation'] as String? ?? '';
      final sourceUrl = data['source_url'] as String? ?? '';

      if (!mounted) return;
      setState(() {
        _aiTargets = targets;
        _aiExplanation = explanation;
        _aiSourceUrl = sourceUrl;
        _calculating = false;
        _step = 4;
        _calCtrl.text = targets.calories.round().toString();
        _protCtrl.text = targets.protein.round().toString();
        _carbCtrl.text = targets.carbs.round().toString();
        _fatCtrl.text = targets.fat.round().toString();
        _fibCtrl.text = targets.fiber.round().toString();
      });
    } catch (e) {
      if (!mounted) return;
      // AI unavailable — fall through to review with standard keto defaults
      final defaults = NutritionTargets.defaultTargets;
      setState(() {
        _aiTargets = defaults;
        _aiExplanation = '';
        _aiSourceUrl = '';
        _calcError = 'AI calculation unavailable — showing standard keto defaults. You can adjust the values below.';
        _calculating = false;
        _step = 4;
        _calCtrl.text = defaults.calories.round().toString();
        _protCtrl.text = defaults.protein.round().toString();
        _carbCtrl.text = defaults.carbs.round().toString();
        _fatCtrl.text = defaults.fat.round().toString();
        _fibCtrl.text = defaults.fiber.round().toString();
      });
    }
  }

  Future<void> _save() async {
    final targets = NutritionTargets(
      calories: double.tryParse(_calCtrl.text) ?? _aiTargets!.calories,
      protein: double.tryParse(_protCtrl.text) ?? _aiTargets!.protein,
      carbs: double.tryParse(_carbCtrl.text) ?? _aiTargets!.carbs,
      fat: double.tryParse(_fatCtrl.text) ?? _aiTargets!.fat,
      fiber: double.tryParse(_fibCtrl.text) ?? _aiTargets!.fiber,
    );

    final profile = UserProfile(
      name: _nameCtrl.text.trim(),
      age: _age,
      gender: _gender,
      heightCm: _heightCm,
      weightKg: _weightKg,
      activityLevel: _activity,
      ketoPurpose: _purpose,
      targets: targets,
      aiExplanation: _aiExplanation,
      sourceUrl: _aiSourceUrl,
      unitSystem: _unitSystem,
    );

    final svc = UserProfileService();
    await svc.saveProfile(profile);
    if (!widget.isEditing) await svc.markOnboardingDone();

    if (!mounted) return;
    context.read<MealProvider>().refreshTargets();

    if (widget.isEditing) {
      Navigator.pop(context);
    } else {
      // Navigate to HomeScreen (clear the back-stack), then immediately push
      // the paywall on top. We must NOT await pushAndRemoveUntil here —
      // awaiting it would block until HomeScreen is popped (i.e. forever),
      // so the paywall push would never run.
      final nav = Navigator.of(context);
      nav.pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ),
        (_) => false,
      );
      // HIDDEN: purchase screen disabled — paywall on first launch removed.
      // WidgetsBinding.instance.addPostFrameCallback((_) {
      //   if (!mounted) return;
      //   nav.push(MaterialPageRoute(
      //     builder: (_) => const PurchaseScreen(isDismissible: true),
      //     fullscreenDialog: true,
      //   ));
      // });
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: _step != 3
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Color(0xFF4CAF50)),
                onPressed: _back,
              )
            : const SizedBox.shrink(),
        title: Text(
          widget.isEditing ? 'Edit Profile' : 'Set Up Your Profile',
          style: const TextStyle(
              color: Color(0xFF1A1A1A),
              fontWeight: FontWeight.bold,
              fontSize: 17),
        ),
        bottom: _step < 3
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: (_step + 1) / 3,
                  backgroundColor: const Color(0xFFEEEEEE),
                  color: const Color(0xFF4CAF50),
                  minHeight: 4,
                ),
              )
            : null,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeInOutCubic,
        switchOutCurve: Curves.easeInOutCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        transitionBuilder: (child, anim) {
          final isIncoming = child.key == ValueKey(_step);
          final dir = _forward ? 1.0 : -1.0;
          final begin = isIncoming ? Offset(dir, 0) : Offset(-dir, 0);
          return SlideTransition(
            position: Tween<Offset>(begin: begin, end: Offset.zero)
                .animate(CurvedAnimation(
                    parent: anim, curve: Curves.easeInOutCubic)),
            child: child,
          );
        },
        child: _buildStep(),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _StepPersonal(
          key: const ValueKey(0),
          nameCtrl: _nameCtrl,
          age: _age,
          gender: _gender,
          onAgeChanged: (v) => setState(() => _age = v),
          onGenderChanged: (v) => setState(() => _gender = v),
          onNext: _next,
        );
      case 1:
        return _StepPhysical(
          key: const ValueKey(1),
          heightCm: _heightCm,
          weightKg: _weightKg,
          imperialHeight: _imperialHeight,
          imperialWeight: _imperialWeight,
          onHeightChanged: (v) => setState(() => _heightCm = v),
          onWeightChanged: (v) => setState(() => _weightKg = v),
          onImperialHeightToggle: (v) =>
              setState(() => _imperialHeight = v),
          onImperialWeightToggle: (v) =>
              setState(() => _imperialWeight = v),
          onNext: _next,
        );
      case 2:
        return _StepGoals(
          key: const ValueKey(2),
          activity: _activity,
          purpose: _purpose,
          unitSystem: _unitSystem,
          onActivityChanged: (v) => setState(() => _activity = v),
          onPurposeChanged: (v) => setState(() => _purpose = v),
          onUnitSystemChanged: (v) => setState(() => _unitSystem = v),
          onNext: _next,
        );
      case 3:
        return _StepCalculating(
          key: const ValueKey(3),
          calculating: _calculating,
          error: _calcError,
          onRetry: _calculate,
        );
      case 4:
        return _StepReview(
          key: const ValueKey(4),
          explanation: _aiExplanation,
          notice: _calcError,
          calCtrl: _calCtrl,
          protCtrl: _protCtrl,
          carbCtrl: _carbCtrl,
          fatCtrl: _fatCtrl,
          fibCtrl: _fibCtrl,
          onSave: _save,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 0 – Personal Information
// ═════════════════════════════════════════════════════════════════════════════

class _StepPersonal extends StatelessWidget {
  final TextEditingController nameCtrl;
  final int age;
  final String gender;
  final ValueChanged<int> onAgeChanged;
  final ValueChanged<String> onGenderChanged;
  final VoidCallback onNext;

  const _StepPersonal({
    super.key,
    required this.nameCtrl,
    required this.age,
    required this.gender,
    required this.onAgeChanged,
    required this.onGenderChanged,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: 'Tell us about\nyourself',
      subtitle: 'Step 1 of 3',
      icon: Icons.person_outline_rounded,
      onNext: onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label('Your Name'),
          const SizedBox(height: 8),
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(color: Color(0xFF1A1A1A)),
            decoration: _inputDeco('e.g. Alex'),
          ),

          const SizedBox(height: 20),
          _Label('Age'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: age.toDouble(),
                  min: 10,
                  max: 90,
                  divisions: 80,
                  activeColor: const Color(0xFF4CAF50),
                  label: '$age',
                  onChanged: (v) => onAgeChanged(v.round()),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 54,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$age',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF4CAF50),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          _Label('Gender'),
          const SizedBox(height: 10),
          Row(
            children: ['Male', 'Female', 'Other'].map((g) {
              final selected = g == gender;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onGenderChanged(g),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF4CAF50)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF4CAF50)
                            : const Color(0xFFE0E0E0),
                      ),
                    ),
                    child: Text(
                      g,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : const Color(0xFF666666),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 1 – Physical Stats
// ═════════════════════════════════════════════════════════════════════════════

class _StepPhysical extends StatelessWidget {
  final double heightCm;
  final double weightKg;
  final bool imperialHeight;
  final bool imperialWeight;
  final ValueChanged<double> onHeightChanged;
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<bool> onImperialHeightToggle;
  final ValueChanged<bool> onImperialWeightToggle;
  final VoidCallback onNext;

  const _StepPhysical({
    super.key,
    required this.heightCm,
    required this.weightKg,
    required this.imperialHeight,
    required this.imperialWeight,
    required this.onHeightChanged,
    required this.onWeightChanged,
    required this.onImperialHeightToggle,
    required this.onImperialWeightToggle,
    required this.onNext,
  });

  String get _heightLabel {
    if (!imperialHeight) return '${heightCm.round()} cm';
    final totalIn = heightCm / 2.54;
    final ft = (totalIn ~/ 12);
    final inches = (totalIn % 12).round();
    return "$ft' $inches\"";
  }

  String get _weightLabel {
    if (!imperialWeight) return '${weightKg.round()} kg';
    return '${(weightKg * 2.20462).round()} lbs';
  }

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: 'Your body\nmeasurements',
      subtitle: 'Step 2 of 3',
      icon: Icons.straighten_rounded,
      onNext: onNext,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Height
          Row(
            children: [
              const Expanded(child: _Label('Height')),
              _UnitToggle(
                labelA: 'cm',
                labelB: 'ft',
                imperial: imperialHeight,
                onToggle: onImperialHeightToggle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SliderRow(
            value: imperialHeight ? heightCm / 2.54 : heightCm,
            min: imperialHeight ? 48 : 120,
            max: imperialHeight ? 90 : 230,
            label: _heightLabel,
            onChanged: (v) => onHeightChanged(imperialHeight ? v * 2.54 : v),
          ),

          const SizedBox(height: 24),

          // Weight
          Row(
            children: [
              const Expanded(child: _Label('Weight')),
              _UnitToggle(
                labelA: 'kg',
                labelB: 'lbs',
                imperial: imperialWeight,
                onToggle: onImperialWeightToggle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SliderRow(
            value: imperialWeight ? weightKg * 2.20462 : weightKg,
            min: imperialWeight ? 66 : 30,
            max: imperialWeight ? 440 : 200,
            label: _weightLabel,
            onChanged: (v) =>
                onWeightChanged(imperialWeight ? v / 2.20462 : v),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 2 – Goals
// ═════════════════════════════════════════════════════════════════════════════

class _StepGoals extends StatelessWidget {
  final String activity;
  final String purpose;
  final String unitSystem;
  final ValueChanged<String> onActivityChanged;
  final ValueChanged<String> onPurposeChanged;
  final ValueChanged<String> onUnitSystemChanged;
  final VoidCallback onNext;

  const _StepGoals({
    super.key,
    required this.activity,
    required this.purpose,
    required this.unitSystem,
    required this.onActivityChanged,
    required this.onPurposeChanged,
    required this.onUnitSystemChanged,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: 'Your keto\ngoals',
      subtitle: 'Step 3 of 3',
      icon: Icons.flag_outlined,
      onNext: onNext,
      nextLabel: 'Calculate My Plan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label('Activity Level'),
          const SizedBox(height: 10),
          ...kActivityLevels.map((a) {
            final selected = a == activity;
            return GestureDetector(
              onTap: () => onActivityChanged(a),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF4CAF50).withOpacity(0.1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF4CAF50)
                        : const Color(0xFFE8E8E8),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFFCCCCCC),
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        a,
                        style: TextStyle(
                          color: selected
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFF555555),
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 20),
          _Label('Purpose of Keto Diet'),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: purpose,
                isExpanded: true,
                style: const TextStyle(
                    color: Color(0xFF1A1A1A), fontSize: 14),
                items: kKetoPurposes
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) => v != null ? onPurposeChanged(v) : null,
              ),
            ),
          ),

          const SizedBox(height: 20),
          _Label('Measurement Units'),
          const SizedBox(height: 10),
          Row(
            children: [
              _UnitChip(
                label: 'Metric',
                sublabel: 'grams / ml',
                icon: Icons.straighten,
                selected: unitSystem == 'metric',
                onTap: () => onUnitSystemChanged('metric'),
              ),
              const SizedBox(width: 10),
              _UnitChip(
                label: 'Imperial',
                sublabel: 'oz / cups',
                icon: Icons.local_cafe_outlined,
                selected: unitSystem == 'imperial',
                onTap: () => onUnitSystemChanged('imperial'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  final String label;
  final String sublabel;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _UnitChip({
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF4CAF50).withOpacity(0.1)
                : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? const Color(0xFF4CAF50)
                  : const Color(0xFFE8E8E8),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon,
                  size: 18,
                  color: selected
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFFAAAAAA)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFF1A1A1A),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    sublabel,
                    style: const TextStyle(
                        color: Color(0xFFAAAAAA), fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 3 – Calculating
// ═════════════════════════════════════════════════════════════════════════════

class _StepCalculating extends StatelessWidget {
  final bool calculating;
  final String error;
  final VoidCallback onRetry;

  const _StepCalculating({
    super.key,
    required this.calculating,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (calculating) ...[
              const SizedBox(
                width: 64,
                height: 64,
                child: CircularProgressIndicator(
                  color: Color(0xFF4CAF50),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Calculating your\npersonalised plan...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Our AI is computing your optimal\nketo nutrition targets',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ] else if (error.isNotEmpty) ...[
              const Icon(Icons.error_outline,
                  color: Color(0xFFFF5252), size: 56),
              const SizedBox(height: 24),
              const Text(
                'Calculation Failed',
                style: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF888888), fontSize: 13),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 4 – Review & Adjust Targets
// ═════════════════════════════════════════════════════════════════════════════

class _StepReview extends StatelessWidget {
  final String explanation;
  final String notice;
  final TextEditingController calCtrl;
  final TextEditingController protCtrl;
  final TextEditingController carbCtrl;
  final TextEditingController fatCtrl;
  final TextEditingController fibCtrl;
  final VoidCallback onSave;

  const _StepReview({
    super.key,
    required this.explanation,
    this.notice = '',
    required this.calCtrl,
    required this.protCtrl,
    required this.carbCtrl,
    required this.fatCtrl,
    required this.fibCtrl,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome,
                    color: Color(0xFF4CAF50), size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Personal Plan',
                      style: TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'AI-calculated just for you',
                      style: TextStyle(
                          color: Color(0xFF888888), fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Scrollable targets ───────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (notice.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFCC02)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline,
                            color: Color(0xFFF57F17), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            notice,
                            style: const TextStyle(
                              color: Color(0xFF5D4037),
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (explanation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFF4CAF50).withOpacity(0.2)),
                    ),
                    child: Text(
                      explanation,
                      style: const TextStyle(
                        color: Color(0xFF2E7D32),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                const Text(
                  'Daily Targets',
                  style: TextStyle(
                    color: Color(0xFF555555),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'You can adjust these to your preferences.',
                  style: TextStyle(color: Color(0xFF999999), fontSize: 12),
                ),
                const SizedBox(height: 14),

                _MacroField(
                    ctrl: calCtrl,
                    label: 'Calories',
                    unit: 'kcal',
                    icon: Icons.local_fire_department,
                    color: const Color(0xFF4CAF50)),
                _MacroField(
                    ctrl: protCtrl,
                    label: 'Protein',
                    unit: 'g',
                    icon: Icons.fitness_center,
                    color: const Color(0xFF2196F3)),
                _MacroField(
                    ctrl: carbCtrl,
                    label: 'Net Carbs',
                    unit: 'g',
                    icon: Icons.grain,
                    color: const Color(0xFFFF9800)),
                _MacroField(
                    ctrl: fatCtrl,
                    label: 'Fat',
                    unit: 'g',
                    icon: Icons.opacity,
                    color: const Color(0xFFE91E63)),
                _MacroField(
                    ctrl: fibCtrl,
                    label: 'Fiber',
                    unit: 'g',
                    icon: Icons.eco,
                    color: const Color(0xFF9C27B0)),
              ],
            ),
          ),
        ),

        // ── Pinned save button ───────────────────────────────────────
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text(
                'Save & Start Tracking',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared widgets
// ─────────────────────────────────────────────────────────────────────────────

class _StepShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final VoidCallback onNext;
  final String nextLabel;

  const _StepShell({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    required this.onNext,
    this.nextLabel = 'Continue',
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Step header ──────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF4CAF50), size: 24),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subtitle,
                    style: const TextStyle(
                        color: Color(0xFF4CAF50),
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF1A1A1A),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ── Scrollable content ───────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
            child: child,
          ),
        ),

        // ── Pinned continue button ───────────────────────────────────
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 24),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: Text(
                nextLabel,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF555555),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

InputDecoration _inputDeco(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFBBBBBB)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF4CAF50), width: 1.5),
      ),
    );

class _SliderRow extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final String label;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: const Color(0xFF4CAF50),
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 72,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF4CAF50),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _UnitToggle extends StatelessWidget {
  final String labelA;
  final String labelB;
  final bool imperial;
  final ValueChanged<bool> onToggle;

  const _UnitToggle({
    required this.labelA,
    required this.labelB,
    required this.imperial,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onToggle(!imperial),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFEEEEEE),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [labelA, labelB].map((l) {
            final active = imperial ? l == labelB : l == labelA;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: active ? const Color(0xFF4CAF50) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                l,
                style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF888888),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _MacroField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final String unit;
  final IconData icon;
  final Color color;

  const _MacroField({
    required this.ctrl,
    required this.label,
    required this.unit,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF444444),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(
            width: 80,
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.right,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                suffixText: unit,
                suffixStyle: TextStyle(
                  color: color.withOpacity(0.7),
                  fontSize: 12,
                ),
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
