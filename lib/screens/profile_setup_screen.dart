import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../services/marketing_service.dart';
import '../services/user_profile_service.dart';
import '../providers/meal_provider.dart';
import 'home_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Option item helper
// ─────────────────────────────────────────────────────────────────────────────

class _Opt {
  final String value;
  final String label;
  final String desc;
  const _Opt(this.value, this.label, [this.desc = '']);
}

// ─────────────────────────────────────────────────────────────────────────────
// Question option lists  (mirrors ai-nutrition questionnaire)
// ─────────────────────────────────────────────────────────────────────────────

const _kDietChoices = [
  _Opt('intermittent_fasting', 'Intermittent Fasting',   '#1 most searched diet globally — time-restricted eating windows'),
  _Opt('high_protein',         'High Protein Diet',       'Prioritise protein for fat loss or muscle'),
  _Opt('keto',                 'Ketogenic (Keto)',         'High fat, very low carb — enters fat-burning ketosis'),
  _Opt('mediterranean',        'Mediterranean Diet',       'Ranked #1 overall diet by U.S. News 7 years running'),
  _Opt('anti_inflammatory',    'Anti-Inflammatory Diet',   'Reduce chronic inflammation — PCOS, autoimmune & joint health'),
  _Opt('carnivore',            'Carnivore / Animal-Based', 'Meat, fish, eggs, zero plants'),
  _Opt('plant_based',          'Plant-Based / Vegan',      'Whole foods, minimal or zero animal products'),
  _Opt('not_sure',             "I'm Not Sure Yet",         "We'll recommend your best fit based on your goals"),
];

const _kGoals = <String, List<_Opt>>{
  'not_sure': [
    _Opt('lose_weight_fat',      'Lose Weight & Burn Fat',           'Achieve a sustainable calorie deficit'),
    _Opt('build_muscle_protein', 'Build Muscle & Increase Protein',  'Gain lean mass and strength'),
    _Opt('blood_sugar_insulin',  'Control Blood Sugar & Insulin',    'Manage Type 2 diabetes, pre-diabetes, or insulin resistance'),
    _Opt('inflammation_gut',     'Reduce Inflammation & Heal Gut',   'Address chronic inflammation and digestive health'),
    _Opt('heart_longevity',      'Heart Health & Longevity',         'Lower cholesterol, blood pressure, and cardiovascular risk'),
    _Opt('hormones_energy',      'Hormone Balance & Energy',         'PCOS, thyroid, cortisol, and adrenal fatigue support'),
  ],
  'intermittent_fasting': [
    _Opt('sixteen_eight', '16:8',                       'Fast 16 hrs, eat within 8 hrs — the most popular and beginner-friendly'),
    _Opt('eighteen_six',  '18:6',                       'Fast 18 hrs, eat within 6 hrs — moderate intensity, strong fat-loss results'),
    _Opt('five_two',      '5:2 Method',                 '5 normal days + 2 low-calorie days (~500 kcal) — flexible weekly rhythm'),
    _Opt('omad',          'OMAD (One Meal a Day)',       'Maximum fasting window — intense but simple'),
    _Opt('not_sure_if',   'Help me choose',             'Recommend the best protocol based on my lifestyle and goals'),
  ],
  'high_protein': [
    _Opt('build_muscle',       'Build Muscle & Strength',               'Maximise lean mass gains alongside resistance training'),
    _Opt('fat_loss_muscle',    'Lose Fat While Keeping Muscle',         'Body recomposition — drop weight without sacrificing strength'),
    _Opt('hunger_control',     'Manage Hunger & Reduce Cravings',       'Protein keeps you fuller longer'),
    _Opt('athletic_recovery',  'Athletic Performance & Recovery',       'Fuel and repair muscles faster after training'),
    _Opt('healthy_aging',      'Healthy Ageing & Prevent Muscle Loss',  'Counter sarcopenia and maintain strength as you age'),
    _Opt('metabolic_boost',    'Boost Metabolism & Energy',             'Protein has the highest thermic effect'),
  ],
  'keto': [
    _Opt('weight_loss',      'Weight Loss & Fat Burning',                  'Use ketosis to mobilise and burn stored body fat'),
    _Opt('blood_sugar',      'Blood Sugar & Insulin Control',              'Stabilise glucose, improve insulin sensitivity, manage Type 2 diabetes'),
    _Opt('mental_clarity',   'Mental Clarity & Sustained Energy',          'Eliminate brain fog — ketones are a cleaner fuel for the brain'),
    _Opt('athletic',         'Athletic Performance & Body Composition',    'Fat-adapted endurance, better recovery, lower body fat percentage'),
    _Opt('neurological',     'Neurological Health',                        'Therapeutic ketosis for epilepsy, migraine, or neuroprotection'),
    _Opt('metabolic_health', 'Metabolic Health & Longevity',               'Improve cholesterol, triglycerides, and long-term metabolic markers'),
  ],
  'mediterranean': [
    _Opt('heart_health',       'Heart Health & Longevity',                  'Clinically proven to reduce cardiovascular risk and early mortality'),
    _Opt('weight_management',  'Sustainable Weight Loss',                   'Achieve a healthy weight without deprivation'),
    _Opt('anti_inflammatory',  'Reduce Inflammation',                       'Polyphenols, olive oil, and omega-3s lower inflammation'),
    _Opt('brain_health',       'Brain Health & Dementia Prevention',        "MIND-aligned eating shown to reduce Alzheimer's risk"),
    _Opt('blood_sugar',        'Blood Sugar & Diabetes Management',         'Low-glycemic Mediterranean foods regulate glucose effectively'),
    _Opt('gut_microbiome',     'Gut Health & Microbiome Diversity',         'Fibre-rich plants and fermented foods build a thriving gut microbiome'),
  ],
  'anti_inflammatory': [
    _Opt('pcos_hormones',   'PCOS or Hormonal Imbalance',             'The #1 reason people search anti-inflammatory diets'),
    _Opt('joint_pain',      'Joint Pain, Arthritis or Autoimmune',    'Reduce systemic inflammation driving chronic pain and flares'),
    _Opt('gut_health',      'Gut Health & Digestive Issues',          "Heal leaky gut, IBS, IBD, or Crohn's through food"),
    _Opt('skin_health',     'Skin Health (Acne, Eczema, Psoriasis)',  'Inflammation-driven skin conditions often respond strongly to diet'),
    _Opt('chronic_disease', 'Prevent Chronic Disease & Cancer Risk',  'Long-term anti-inflammatory eating reduces metabolic disease risk'),
    _Opt('energy_brain',    'Fatigue, Brain Fog & Mental Health',     'Neuroinflammation is increasingly linked to depression, anxiety, and low energy'),
  ],
  'carnivore': [
    _Opt('weight_fat_loss',         'Rapid Weight Loss & Fat Burning',          'Zero-carb, high satiety eating for aggressive fat loss'),
    _Opt('eliminate_sensitivities', 'Eliminate Food Sensitivities',             'Identify and remove plant antigens, lectins, or oxalates'),
    _Opt('autoimmune_inflammation', 'Autoimmune & Inflammation Relief',         'Strict elimination to calm chronic inflammation and autoimmune flares'),
    _Opt('mental_clarity',          'Mental Clarity & Mood Stability',          'High saturated fat and B12 shown to support neurotransmitter production'),
    _Opt('simplify_eating',         'Simplify Eating & Cut Processed Food',     'The simplest possible eating protocol — zero decision fatigue'),
    _Opt('strength_performance',    'Strength, Muscle & Athletic Performance',  'Maximum protein from animal sources for body composition goals'),
  ],
  'plant_based': [
    _Opt('flexitarian',  'Flexitarian',                        'Mostly plants with occasional meat or fish'),
    _Opt('vegetarian',   'Vegetarian',                         'No meat, includes dairy and/or eggs (lacto-ovo)'),
    _Opt('fully_vegan',  'Fully Vegan',                        'Zero animal products — strict whole-food plant nutrition'),
    _Opt('wfpb',         'Whole Food Plant-Based (WFPB)',      'Unprocessed plants only — no refined oils or added sugars'),
  ],
};

const _kLifestyleHabits = [
  _Opt('high_carb_processed',  'Mostly carbs, fast food, or snacks',           'Bread, pasta, takeaway, processed snacks — carb-dominant eating'),
  _Opt('balanced_not_working', 'Fairly balanced but not getting results',       'Eating reasonably well but not seeing the outcomes you want'),
  _Opt('meat_protein_heavy',   'Heavy on meat and protein already',             'Animal proteins and fats form the core of most meals'),
  _Opt('plant_forward',        'Lots of vegetables, fruits, and whole grains',  'Already eat a plant-forward, nutrient-dense diet'),
  _Opt('skip_irregular',       'Skip meals or eat at irregular times',          'Busy schedule — no set pattern, often eating late or missing meals'),
  _Opt('social_restaurant',    'Frequent dining out or social eating',          'Social occasions and restaurants drive most food choices'),
];

// ─────────────────────────────────────────────────────────────────────────────
// Source URL parser — handles single string, list, or sources-array formats
// ─────────────────────────────────────────────────────────────────────────────

/// Extracts all citation URLs from the nutrition API response.
///
/// The backend returns:
///   { "citations": [ { "url": "...", "title": "...", ... }, ... ] }
///
/// Uses explicit [is] checks rather than [whereType] to avoid Dart generic
/// reification issues where Map<String, dynamic> instances may not pass
/// a [whereType<Map<String, dynamic>>] filter at runtime.
List<String> _parseSourceUrls(Map<String, dynamic> data) {
  // Primary format: citations array of objects each containing a "url" field
  final raw = data['citations'];
  if (raw is List && raw.isNotEmpty) {
    final urls = <String>[];
    for (final item in raw) {
      if (item is Map) {
        final url = item['url'];
        if (url is String && url.isNotEmpty) urls.add(url);
      }
    }
    if (urls.isNotEmpty) return urls;
  }
  // Fallback A: flat list of URL strings  { "sourceUrls": ["url1", "url2"] }
  final rawList = data['sourceUrls'];
  if (rawList is List && rawList.isNotEmpty) {
    final urls = rawList.whereType<String>().where((u) => u.isNotEmpty).toList();
    if (urls.isNotEmpty) return urls;
  }
  // Fallback B: single URL under common keys
  for (final key in ['sourceUrl', 'source', 'citationUrl']) {
    final url = data[key];
    if (url is String && url.isNotEmpty) return [url];
  }
  return [];
}

// ─────────────────────────────────────────────────────────────────────────────
// Range mapping helpers (exact values → API range keys for backward compat)
// ─────────────────────────────────────────────────────────────────────────────

String _ageToRange(int age) {
  if (age < 18) return 'under_18';
  if (age <= 24) return '18_24';
  if (age <= 34) return '25_34';
  if (age <= 44) return '35_44';
  if (age <= 54) return '45_54';
  if (age <= 64) return '55_64';
  return '65_plus';
}

String _heightToRange(double cm) {
  if (cm < 152) return 'under_152';
  if (cm <= 160) return '152_160';
  if (cm <= 168) return '163_168';
  if (cm <= 175) return '170_175';
  if (cm <= 183) return '178_183';
  return 'over_183';
}

String _weightToRange(double kg) {
  if (kg < 50) return 'under_50kg';
  if (kg <= 59) return '50_59kg';
  if (kg <= 68) return '60_68kg';
  if (kg <= 77) return '69_77kg';
  if (kg <= 86) return '78_86kg';
  if (kg <= 95) return '87_95kg';
  if (kg <= 104) return '96_104kg';
  return 'over_105kg';
}

const _kActivityLevels = [
  _Opt('sedentary',         'Sedentary',          'Desk job or mostly sitting, little to no exercise'),
  _Opt('lightly_active',    'Lightly Active',     'Light exercise 1–3 days/week or a daily 20–30 min walk'),
  _Opt('moderately_active', 'Moderately Active',  'Moderate exercise 3–5 days per week'),
  _Opt('very_active',       'Very Active',        'Hard exercise 6–7 days/week or a physically demanding job'),
  _Opt('extremely_active',  'Extremely Active',   'Intense daily training, competitive athlete, or very hard physical labour'),
];

const _kHealthGoals = [
  _Opt('weight_loss',         'Lose weight & burn fat'),
  _Opt('muscle_gain',         'Build muscle & boost protein'),
  _Opt('blood_sugar',         'Control blood sugar & insulin'),
  _Opt('gut_health',          'Improve gut health & digestion'),
  _Opt('reduce_inflammation', 'Reduce inflammation & pain'),
  _Opt('hormone_balance',     'Balance hormones (PCOS, thyroid)'),
  _Opt('heart_health',        'Heart health & longevity'),
  _Opt('better_energy',       'More energy & mental clarity'),
  _Opt('brain_health',        'Brain health & memory'),
  _Opt('better_sleep',        'Better sleep & stress recovery'),
];

const _kHealthConditions = [
  _Opt('type2_diabetes', 'Type 2 Diabetes or Pre-diabetes'),
  _Opt('cardiovascular', 'Cardiovascular disease'),
  _Opt('hypertension',   'High blood pressure (Hypertension)'),
  _Opt('thyroid',        'Thyroid condition'),
  _Opt('pcos',           'PCOS (Polycystic Ovary Syndrome)'),
  _Opt('digestive',      "Digestive issues (IBS, Crohn's, IBD)"),
  _Opt('none',           'None of the above'),
  _Opt('prefer_not',     'Prefer not to say'),
];

const _kFoodRestrictions = [
  _Opt('gluten_free',  'Gluten-free / Celiac disease'),
  _Opt('lactose',      'Lactose intolerant'),
  _Opt('nut_allergy',  'Tree nut allergy'),
  _Opt('shellfish',    'Shellfish allergy'),
  _Opt('soy',          'Soy allergy or intolerance'),
  _Opt('halal',        'Halal'),
  _Opt('kosher',       'Kosher'),
  _Opt('none',         'No restrictions'),
];

const _kMealFrequencies = [
  _Opt('one_meal',    '1 meal (OMAD)',           'All nutrition concentrated in a single sitting'),
  _Opt('two_meals',   '2 meals',                 'Typically a larger brunch and dinner'),
  _Opt('three_meals', '3 meals',                 'Traditional breakfast, lunch, and dinner'),
  _Opt('four_five',   '4–5 smaller meals',       'Frequent smaller portions throughout the day'),
  _Opt('flexible',    'Flexible / No preference','Varies day to day depending on schedule'),
];

// ─────────────────────────────────────────────────────────────────────────────
// Goal key helper
// ─────────────────────────────────────────────────────────────────────────────

String _goalKey(String dietChoice) {
  switch (dietChoice) {
    case 'intermittent_fasting': return 'if_protocol';
    case 'high_protein':         return 'high_protein_goal';
    case 'keto':                 return 'keto_goal';
    case 'mediterranean':        return 'med_goal';
    case 'anti_inflammatory':    return 'anti_inflammatory_goal';
    case 'carnivore':            return 'carnivore_goal';
    case 'plant_based':          return 'vegan_approach';
    default:                     return 'general_goal';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class ProfileSetupScreen extends StatefulWidget {
  /// When [isEditing] is true the screen is opened from Settings to update
  /// an existing profile (skips onboarding completion flag).
  final bool isEditing;
  const ProfileSetupScreen({super.key, this.isEditing = false});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  // Step indices:
  //  0  Personal (name + age + height + weight)
  //  1  Dietary Approach
  //  2  Your Goal (diet-specific or general_goal for not_sure)
  //  3  Current Eating Habits (only for not_sure)
  //  4  Activity Level
  //  5  Health Goals (multi)
  //  6  Health Conditions (multi)
  //  7  Food Restrictions (multi)
  //  8  Meal Frequency + Unit System
  //  9  Calculating
  // 10  Review

  int _step = 0;
  bool _forward = true;

  // Step 0
  final _nameCtrl = TextEditingController();

  // Step 1
  String _dietChoice = '';

  // Step 2
  String _dietGoal = '';

  // Step 3 (not_sure only)
  String _lifestyleHabits = '';

  // Step 4 – exact body values (stored internally in metric)
  int    _age      = 30;
  double _heightCm = 170.0;
  double _weightKg = 70.0;

  // Step 5
  String _activityLevel = '';

  // Step 6
  List<String> _healthGoals = [];

  // Step 7
  List<String> _healthConditions = [];

  // Step 8
  List<String> _foodRestrictions = [];

  // Step 9
  String _mealFrequency = '';
  String _unitSystem = 'metric';

  // Email capture (step 11)
  final _emailCtrl = TextEditingController();

  // Steps 10–11
  bool _calculating = false;
  String _calcError = '';
  NutritionTargets? _aiTargets;
  String _aiExplanation = '';
  List<String> _sourceUrls = [];
  late TextEditingController _calCtrl, _protCtrl, _carbCtrl, _fatCtrl, _fibCtrl;

  // Body input controllers (step 4)
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCmCtrl;
  late TextEditingController _heightFtCtrl;
  late TextEditingController _heightInCtrl;
  late TextEditingController _weightKgCtrl;
  late TextEditingController _weightLbCtrl;

  // ── Init ──────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _calCtrl  = TextEditingController();
    _protCtrl = TextEditingController();
    _carbCtrl = TextEditingController();
    _fatCtrl  = TextEditingController();
    _fibCtrl  = TextEditingController();

    // Auto-detect unit system from device locale
    final cc = WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    _unitSystem = (cc == 'US') ? 'imperial' : 'metric';

    // Initialise body controllers with defaults
    _ageCtrl      = TextEditingController(text: '30');
    _heightCmCtrl = TextEditingController(text: '170');
    _heightFtCtrl = TextEditingController(text: '5');
    _heightInCtrl = TextEditingController(text: '7');
    _weightKgCtrl = TextEditingController(text: '70');
    _weightLbCtrl = TextEditingController(text: '154');

    if (widget.isEditing) _loadExistingProfile();
  }

  Future<void> _loadExistingProfile() async {
    final profile = await UserProfileService().loadProfile();
    if (profile == null || !mounted) return;

    // Populate body controllers from stored exact values
    final totalInches = profile.heightCm / 2.54;
    _ageCtrl.text      = profile.age.toString();
    _heightCmCtrl.text = profile.heightCm.round().toString();
    _heightFtCtrl.text = (totalInches ~/ 12).toString();
    _heightInCtrl.text = (totalInches % 12).round().toString();
    _weightKgCtrl.text = profile.weightKg.round().toString();
    _weightLbCtrl.text = (profile.weightKg * 2.205).round().toString();

    setState(() {
      _nameCtrl.text    = profile.name;
      _dietChoice       = profile.dietChoice;
      _dietGoal         = profile.dietGoal;
      _lifestyleHabits  = profile.lifestyleHabits;
      _age              = profile.age;
      _heightCm         = profile.heightCm;
      _weightKg         = profile.weightKg;
      _activityLevel    = profile.activityLevel;
      _healthGoals      = List.from(profile.healthGoals);
      _healthConditions = List.from(profile.healthConditions);
      _foodRestrictions = List.from(profile.foodRestrictions);
      _mealFrequency    = profile.mealFrequency;
      _unitSystem       = profile.unitSystem;
      _sourceUrls       = List.from(profile.sourceUrls);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _calCtrl.dispose();
    _protCtrl.dispose();
    _carbCtrl.dispose();
    _fatCtrl.dispose();
    _fibCtrl.dispose();
    _ageCtrl.dispose();
    _heightCmCtrl.dispose();
    _heightFtCtrl.dispose();
    _heightInCtrl.dispose();
    _weightKgCtrl.dispose();
    _weightLbCtrl.dispose();
    super.dispose();
  }

  // ── Body input helpers ────────────────────────────────────────────────────

  /// Reads body controllers into state vars. Does NOT call setState.
  void _readBodyFromControllers() {
    final age = int.tryParse(_ageCtrl.text.trim());
    if (age != null) _age = age;

    if (_unitSystem == 'imperial') {
      final ft   = int.tryParse(_heightFtCtrl.text.trim()) ?? 5;
      final inch = int.tryParse(_heightInCtrl.text.trim()) ?? 7;
      _heightCm  = ft * 30.48 + inch * 2.54;
      final lbs  = double.tryParse(_weightLbCtrl.text.trim());
      if (lbs != null) _weightKg = lbs / 2.205;
    } else {
      final cm = double.tryParse(_heightCmCtrl.text.trim());
      if (cm != null) _heightCm = cm;
      final kg = double.tryParse(_weightKgCtrl.text.trim());
      if (kg != null) _weightKg = kg;
    }
  }

  // ── Progress ──────────────────────────────────────────────────────────────

  bool get _isNotSure => _dietChoice == 'not_sure';

  /// Total data-collection steps (before calculating).
  int get _totalSteps => _isNotSure ? 9 : 8;

  /// Logical step number for the progress bar (0-based, excludes skipped steps).
  int get _logicalStep {
    if (_step >= 9) return _totalSteps;
    if (!_isNotSure && _step >= 4) return _step - 1; // step 3 skipped
    return _step;
  }

  // ── Navigation ────────────────────────────────────────────────────────────

  void _next() {
    if (!_canProceed()) return;
    if (_step == 2 && !_isNotSure) {
      // skip lifestyle habits step
      setState(() { _forward = true; _step = 4; });
      return;
    }
    if (_step == 8) {
      _calculate();
      return;
    }
    setState(() { _forward = true; _step++; });
  }

  void _back() {
    if (_step == 11) return; // profile already saved — no going back
    if (_step == 0) { Navigator.pop(context); return; }
    if (_step == 9 || _step == 10) {
      setState(() {
        _forward = false;
        _step = 8;
        _calculating = false;
        _calcError = '';
      });
      return;
    }
    if (_step == 4 && !_isNotSure) {
      // step 3 was skipped, go back to step 2
      setState(() { _forward = false; _step = 2; });
      return;
    }
    setState(() { _forward = false; _step--; });
  }

  bool _canProceed() {
    switch (_step) {
      case 0:
        if (_nameCtrl.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter your name')),
          );
          return false;
        }
        _readBodyFromControllers();
        if (_age < 10 || _age > 120) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter a valid age (10–120 years)')),
          );
          return false;
        }
        if (_heightCm < 100 || _heightCm > 280) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter a valid height')),
          );
          return false;
        }
        if (_weightKg < 20 || _weightKg > 500) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter a valid weight')),
          );
          return false;
        }
        return true;
      case 1:
        if (_dietChoice.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select a dietary approach')),
          );
          return false;
        }
        return true;
      case 2:
        if (_dietGoal.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select your goal')),
          );
          return false;
        }
        return true;
      case 3:
        if (_lifestyleHabits.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select your current eating habits')),
          );
          return false;
        }
        return true;
      case 4:
        if (_activityLevel.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select your activity level')),
          );
          return false;
        }
        return true;
      case 5:
        if (_healthGoals.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select at least one health goal')),
          );
          return false;
        }
        return true;
      case 6:
        if (_healthConditions.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select at least one option')),
          );
          return false;
        }
        return true;
      case 7:
        if (_foodRestrictions.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select at least one option')),
          );
          return false;
        }
        return true;
      case 8:
        if (_mealFrequency.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select your meal frequency')),
          );
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  // ── Calculation ───────────────────────────────────────────────────────────

  Map<String, dynamic> _buildPayload() {
    final payload = <String, dynamic>{
      'age':              _ageToRange(_age),
      'height':           _heightToRange(_heightCm),
      'weight':           _weightToRange(_weightKg),
      'activity':         _activityLevel,
      'health_goals':     _healthGoals,
      'health_conditions': _healthConditions
          .where((v) => v != 'none' && v != 'prefer_not').toList(),
      'food_restrictions': _foodRestrictions
          .where((v) => v != 'none').toList(),
      'meal_frequency':   _mealFrequency,
      'diet_choice':      _dietChoice,
    };
    if (_isNotSure) {
      payload['general_goal']     = _dietGoal;
      if (_lifestyleHabits.isNotEmpty) {
        payload['lifestyle_habits'] = _lifestyleHabits;
      }
    } else {
      payload[_goalKey(_dietChoice)] = _dietGoal;
    }
    return payload;
  }

  Future<void> _calculate() async {
    setState(() {
      _forward = true;
      _step = 9;
      _calculating = true;
      _calcError = '';
      _aiTargets = null;
      _aiExplanation = '';
    });

    try {
      final data = await ApiService().calculateNutrition(_buildPayload());
      final targets     = NutritionTargets.fromApiResponse(data);
      final explanation = data['personalizedInsights'] as String? ?? '';
      final sourceUrls  = _parseSourceUrls(data);

      // Persist URLs immediately so the settings screen shows them
      // even if the user exits without completing the full save flow.
      if (sourceUrls.isNotEmpty) {
        await UserProfileService().saveSourceUrls(sourceUrls);
      }

      if (!mounted) return;
      setState(() {
        _aiTargets     = targets;
        _aiExplanation = explanation;
        _sourceUrls    = sourceUrls;
        _calculating   = false;
        _step          = 10;
        _calCtrl.text  = targets.calories.round().toString();
        _protCtrl.text = targets.protein.round().toString();
        _carbCtrl.text = targets.carbs.round().toString();
        _fatCtrl.text  = targets.fat.round().toString();
        _fibCtrl.text  = targets.fiber.round().toString();
      });
    } catch (e) {
      if (!mounted) return;
      final defaults = NutritionTargets.defaultTargets;
      setState(() {
        _aiTargets     = defaults;
        _aiExplanation = '';
        _calcError     = 'AI calculation unavailable — showing standard defaults. You can adjust the values below.';
        _calculating   = false;
        _step          = 10;
        _calCtrl.text  = defaults.calories.round().toString();
        _protCtrl.text = defaults.protein.round().toString();
        _carbCtrl.text = defaults.carbs.round().toString();
        _fatCtrl.text  = defaults.fat.round().toString();
        _fibCtrl.text  = defaults.fiber.round().toString();
      });
    }
  }

  // ── Save ──────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    final targets = NutritionTargets(
      calories: double.tryParse(_calCtrl.text) ?? _aiTargets!.calories,
      protein:  double.tryParse(_protCtrl.text) ?? _aiTargets!.protein,
      carbs:    double.tryParse(_carbCtrl.text) ?? _aiTargets!.carbs,
      fat:      double.tryParse(_fatCtrl.text)  ?? _aiTargets!.fat,
      fiber:    double.tryParse(_fibCtrl.text)  ?? _aiTargets!.fiber,
    );

    final profile = UserProfile(
      name:             _nameCtrl.text.trim(),
      age:              _age,
      heightCm:         _heightCm,
      weightKg:         _weightKg,
      activityLevel:    _activityLevel,
      dietChoice:       _dietChoice,
      dietGoal:         _dietGoal,
      lifestyleHabits:  _lifestyleHabits,
      healthGoals:      _healthGoals,
      healthConditions: _healthConditions,
      foodRestrictions: _foodRestrictions,
      mealFrequency:    _mealFrequency,
      targets:          targets,
      aiExplanation:    _aiExplanation,
      unitSystem:       _unitSystem,
      sourceUrls:       _sourceUrls,
    );

    final svc = UserProfileService();
    await svc.saveProfile(profile);
    if (!widget.isEditing) await svc.markOnboardingDone();

    if (!mounted) return;
    context.read<MealProvider>().refreshTargets();

    if (widget.isEditing) {
      Navigator.pop(context);
    } else {
      setState(() { _forward = true; _step = 11; });
    }
  }

  void _finishSetup() {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
      (_) => false,
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: _step != 10 && _step != 11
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
        bottom: _step < 10
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: (_logicalStep + 1) / _totalSteps,
                  backgroundColor: const Color(0xFFEEEEEE),
                  color: const Color(0xFF4CAF50),
                  minHeight: 4,
                ),
              )
            : null,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 340),
        switchInCurve: Curves.easeInOutCubic,
        switchOutCurve: Curves.easeInOutCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [...previousChildren, if (currentChild != null) currentChild],
        ),
        transitionBuilder: (child, anim) {
          final isIncoming = child.key == ValueKey(_step);
          final dir = _forward ? 1.0 : -1.0;
          final begin = isIncoming ? Offset(dir, 0) : Offset(-dir, 0);
          return SlideTransition(
            position: Tween<Offset>(begin: begin, end: Offset.zero)
                .animate(CurvedAnimation(parent: anim, curve: Curves.easeInOutCubic)),
            child: child,
          );
        },
        child: _buildStep(),
      ),
    );
  }

  Widget _buildStep() {
    final stepLabel = 'Step ${_logicalStep + 1} of $_totalSteps';
    switch (_step) {
      case 0:
        return _StepPersonal(
          key: const ValueKey(0),
          stepLabel: stepLabel,
          nameCtrl: _nameCtrl,
          unitSystem: _unitSystem,
          ageCtrl: _ageCtrl,
          heightCmCtrl: _heightCmCtrl,
          heightFtCtrl: _heightFtCtrl,
          heightInCtrl: _heightInCtrl,
          weightKgCtrl: _weightKgCtrl,
          weightLbCtrl: _weightLbCtrl,
          onNext: _next,
        );
      case 1:
        return _StepSingleSelect(
          key: const ValueKey(1),
          stepLabel: stepLabel,
          title: 'Your dietary\napproach',
          icon: Icons.restaurant_menu_rounded,
          subtitle: "Pick one you already have in mind, or choose the last option and we'll recommend the right fit.",
          options: _kDietChoices,
          selected: _dietChoice,
          onChanged: (v) => setState(() {
            _dietChoice = v;
            _dietGoal = ''; // reset goal when diet changes
          }),
          onNext: _next,
        );
      case 2:
        return _StepSingleSelect(
          key: ValueKey('goal_$_dietChoice'),
          stepLabel: stepLabel,
          title: _step2Title,
          icon: Icons.flag_outlined,
          options: _kGoals[_dietChoice] ?? [],
          selected: _dietGoal,
          onChanged: (v) => setState(() => _dietGoal = v),
          onNext: _next,
        );
      case 3:
        return _StepSingleSelect(
          key: const ValueKey(3),
          stepLabel: stepLabel,
          title: 'Your current\neating habits',
          icon: Icons.fork_right_rounded,
          subtitle: "This helps us avoid recommending a diet that clashes with your real-life eating patterns.",
          options: _kLifestyleHabits,
          selected: _lifestyleHabits,
          onChanged: (v) => setState(() => _lifestyleHabits = v),
          onNext: _next,
        );
      case 4:
        return _StepSingleSelect(
          key: const ValueKey(4),
          stepLabel: stepLabel,
          title: 'Your activity\nlevel',
          icon: Icons.directions_run_rounded,
          subtitle: "Be honest — your activity level directly determines how many calories you burn daily.",
          options: _kActivityLevels,
          selected: _activityLevel,
          onChanged: (v) => setState(() => _activityLevel = v),
          onNext: _next,
        );
      case 5:
        return _StepMultiSelect(
          key: const ValueKey(5),
          stepLabel: stepLabel,
          title: 'Health goals',
          icon: Icons.favorite_border_rounded,
          subtitle: 'Select all that apply — the more you choose, the more precise your plan.',
          options: _kHealthGoals,
          selected: _healthGoals,
          noneValues: const [],
          onChanged: (v) => setState(() => _healthGoals = v),
          onNext: _next,
        );
      case 6:
        return _StepMultiSelect(
          key: const ValueKey(6),
          stepLabel: stepLabel,
          title: 'Health conditions',
          icon: Icons.medical_information_outlined,
          subtitle: 'This helps us flag important safety considerations and dietary adjustments.',
          options: _kHealthConditions,
          selected: _healthConditions,
          noneValues: const ['none', 'prefer_not'],
          onChanged: (v) => setState(() => _healthConditions = v),
          onNext: _next,
        );
      case 7:
        return _StepMultiSelect(
          key: const ValueKey(7),
          stepLabel: stepLabel,
          title: 'Food restrictions',
          icon: Icons.no_food_outlined,
          subtitle: 'Select all that apply so we can exclude unsuitable recommendations.',
          options: _kFoodRestrictions,
          selected: _foodRestrictions,
          noneValues: const ['none'],
          onChanged: (v) => setState(() => _foodRestrictions = v),
          onNext: _next,
        );
      case 8:
        return _StepMealFrequency(
          key: const ValueKey(8),
          stepLabel: stepLabel,
          mealFrequency: _mealFrequency,
          unitSystem: _unitSystem,
          onMealFreqChanged: (v) => setState(() => _mealFrequency = v),
          onUnitSystemChanged: (v) => setState(() => _unitSystem = v),
          onNext: _next,
        );
      case 9:
        return _StepCalculating(
          key: const ValueKey(9),
          calculating: _calculating,
          error: _calcError,
          onRetry: _calculate,
        );
      case 10:
        return _StepReview(
          key: const ValueKey(10),
          explanation: _aiExplanation,
          notice: _calcError,
          calCtrl: _calCtrl,
          protCtrl: _protCtrl,
          carbCtrl: _carbCtrl,
          fatCtrl: _fatCtrl,
          fibCtrl: _fibCtrl,
          onSave: _save,
        );
      case 11:
        return _StepEmail(
          key: const ValueKey(11),
          emailCtrl: _emailCtrl,
          onSkip: _finishSetup,
          onContinue: (email) {
            if (email.isNotEmpty) {
              MarketingService().saveEmail(email);
            }
            _finishSetup();
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  String get _step2Title {
    switch (_dietChoice) {
      case 'not_sure':            return 'Your primary\nhealth goal';
      case 'intermittent_fasting':return 'Which fasting\nprotocol?';
      case 'high_protein':        return 'Your high protein\ngoal';
      case 'keto':                return 'Your primary\nketo goal';
      case 'mediterranean':       return 'Your Mediterranean\ngoal';
      case 'anti_inflammatory':   return 'What drives your\ninterest?';
      case 'carnivore':           return 'Your carnivore\ngoal';
      case 'plant_based':         return 'Your plant-based\napproach';
      default:                    return 'Your goal';
    }
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 0 – Personal (name + age + height + weight)
// ═════════════════════════════════════════════════════════════════════════════

class _StepPersonal extends StatelessWidget {
  final String stepLabel;
  final TextEditingController nameCtrl;
  final String unitSystem;
  final TextEditingController ageCtrl;
  final TextEditingController heightCmCtrl;
  final TextEditingController heightFtCtrl;
  final TextEditingController heightInCtrl;
  final TextEditingController weightKgCtrl;
  final TextEditingController weightLbCtrl;
  final VoidCallback onNext;

  const _StepPersonal({
    super.key,
    required this.stepLabel,
    required this.nameCtrl,
    required this.unitSystem,
    required this.ageCtrl,
    required this.heightCmCtrl,
    required this.heightFtCtrl,
    required this.heightInCtrl,
    required this.weightKgCtrl,
    required this.weightLbCtrl,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final isImperial = unitSystem == 'imperial';
    return _StepShell(
      title: 'Tell us about\nyourself',
      stepLabel: stepLabel,
      icon: Icons.person_outline_rounded,
      subtitle: 'Your measurements help us calculate your personal daily nutrition targets.',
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
            onChanged: (_) {},
          ),
          const SizedBox(height: 20),
          _Label('Age'),
          const SizedBox(height: 8),
          TextField(
            controller: ageCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(color: Color(0xFF1A1A1A)),
            decoration: _inputDeco('e.g. 30').copyWith(suffixText: 'years'),
          ),
          const SizedBox(height: 20),
          _Label('Height'),
          const SizedBox(height: 8),
          if (isImperial)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: heightFtCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: Color(0xFF1A1A1A)),
                    decoration: _inputDeco('5').copyWith(suffixText: 'ft'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: heightInCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(color: Color(0xFF1A1A1A)),
                    decoration: _inputDeco('7').copyWith(suffixText: 'in'),
                  ),
                ),
              ],
            )
          else
            TextField(
              controller: heightCmCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              style: const TextStyle(color: Color(0xFF1A1A1A)),
              decoration: _inputDeco('170').copyWith(suffixText: 'cm'),
            ),
          const SizedBox(height: 20),
          _Label('Weight'),
          const SizedBox(height: 8),
          TextField(
            controller: isImperial ? weightLbCtrl : weightKgCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            style: const TextStyle(color: Color(0xFF1A1A1A)),
            decoration: _inputDeco(isImperial ? '154' : '70').copyWith(
              suffixText: isImperial ? 'lbs' : 'kg',
            ),
          ),
        ],
      ),
    );
  }
}


// ═════════════════════════════════════════════════════════════════════════════
// Generic single-select step
// ═════════════════════════════════════════════════════════════════════════════

class _StepSingleSelect extends StatelessWidget {
  final String stepLabel;
  final String title;
  final IconData icon;
  final String? subtitle;
  final List<_Opt> options;
  final String selected;
  final ValueChanged<String> onChanged;
  final VoidCallback onNext;
  final String nextLabel;

  const _StepSingleSelect({
    super.key,
    required this.stepLabel,
    required this.title,
    required this.icon,
    this.subtitle,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.onNext,
    this.nextLabel = 'Continue',
  });

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: title,
      stepLabel: stepLabel,
      icon: icon,
      subtitle: subtitle,
      onNext: onNext,
      nextLabel: nextLabel,
      child: Column(
        children: options.map((opt) => _OptionCard(
          label: opt.label,
          desc: opt.desc,
          selected: selected == opt.value,
          onTap: () => onChanged(opt.value),
        )).toList(),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Generic multi-select step
// ═════════════════════════════════════════════════════════════════════════════

class _StepMultiSelect extends StatelessWidget {
  final String stepLabel;
  final String title;
  final IconData icon;
  final String subtitle;
  final List<_Opt> options;
  final List<String> selected;
  final List<String> noneValues; // selecting these clears all others
  final ValueChanged<List<String>> onChanged;
  final VoidCallback onNext;

  const _StepMultiSelect({
    super.key,
    required this.stepLabel,
    required this.title,
    required this.icon,
    required this.subtitle,
    required this.options,
    required this.selected,
    required this.noneValues,
    required this.onChanged,
    required this.onNext,
  });

  void _toggle(String value) {
    if (noneValues.contains(value)) {
      // exclusive none selection
      onChanged(selected.contains(value) ? [] : [value]);
    } else {
      final withoutNone = selected.where((v) => !noneValues.contains(v)).toList();
      if (withoutNone.contains(value)) {
        onChanged(withoutNone.where((v) => v != value).toList());
      } else {
        onChanged([...withoutNone, value]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: title,
      stepLabel: stepLabel,
      icon: icon,
      subtitle: subtitle,
      onNext: onNext,
      child: Column(
        children: options.map((opt) => _MultiOptionCard(
          label: opt.label,
          selected: selected.contains(opt.value),
          onTap: () => _toggle(opt.value),
        )).toList(),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Step 4 – Body (age + height + weight – manual text input)
// ═════════════════════════════════════════════════════════════════════════════

// ═════════════════════════════════════════════════════════════════════════════
// Step 8 – Meal Frequency + Unit System
// ═════════════════════════════════════════════════════════════════════════════

class _StepMealFrequency extends StatelessWidget {
  final String stepLabel;
  final String mealFrequency;
  final String unitSystem;
  final ValueChanged<String> onMealFreqChanged;
  final ValueChanged<String> onUnitSystemChanged;
  final VoidCallback onNext;

  const _StepMealFrequency({
    super.key,
    required this.stepLabel,
    required this.mealFrequency,
    required this.unitSystem,
    required this.onMealFreqChanged,
    required this.onUnitSystemChanged,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: 'Meal habits &\npreferences',
      stepLabel: stepLabel,
      icon: Icons.access_time_rounded,
      subtitle: 'This shapes how we distribute your daily nutrition targets across the day.',
      onNext: onNext,
      nextLabel: 'Calculate My Plan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label('Meals Per Day'),
          const SizedBox(height: 10),
          ..._kMealFrequencies.map((opt) => _OptionCard(
            label: opt.label,
            desc: opt.desc,
            selected: mealFrequency == opt.value,
            onTap: () => onMealFreqChanged(opt.value),
          )),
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

// ═════════════════════════════════════════════════════════════════════════════
// Step 10 – Calculating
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
                'Building your\npersonalised plan...',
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
                'Our AI is computing your optimal\nnutrition targets based on your answers',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ] else if (error.isNotEmpty) ...[
              const Icon(Icons.error_outline, color: Color(0xFFFF5252), size: 56),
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
                style: const TextStyle(color: Color(0xFF888888), fontSize: 13),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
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
// Step 11 – Review & Adjust Targets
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
                      style: TextStyle(color: Color(0xFF888888), fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
                  'DAILY TARGETS',
                  style: TextStyle(
                    color: Color(0xFF555555),
                    fontSize: 12,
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
  final String stepLabel;
  final IconData icon;
  final String? subtitle;
  final Widget child;
  final VoidCallback onNext;
  final String nextLabel;

  const _StepShell({
    required this.title,
    required this.stepLabel,
    required this.icon,
    this.subtitle,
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stepLabel,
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
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                            color: Color(0xFF888888),
                            fontSize: 13,
                            height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: child,
          ),
        ),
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

class _OptionCard extends StatelessWidget {
  final String label;
  final String desc;
  final bool selected;
  final VoidCallback onTap;

  const _OptionCard({
    required this.label,
    this.desc = '',
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF4CAF50).withOpacity(0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF4CAF50) : const Color(0xFFE8E8E8),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected
                  ? const Color(0xFF4CAF50)
                  : const Color(0xFFCCCCCC),
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFF1A1A1A),
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: const TextStyle(
                          color: Color(0xFF888888), fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MultiOptionCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MultiOptionCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF4CAF50).withOpacity(0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF4CAF50) : const Color(0xFFE8E8E8),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.check_box
                  : Icons.check_box_outline_blank,
              color: selected
                  ? const Color(0xFF4CAF50)
                  : const Color(0xFFCCCCCC),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF555555),
                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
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
// Step 11 – Optional Email Capture
// ═════════════════════════════════════════════════════════════════════════════

class _StepEmail extends StatelessWidget {
  final TextEditingController emailCtrl;
  final VoidCallback onSkip;
  final ValueChanged<String> onContinue;

  const _StepEmail({
    super.key,
    required this.emailCtrl,
    required this.onSkip,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mail_outline_rounded,
                    color: Color(0xFF4CAF50), size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'One last thing!',
                      style: TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Want to stay in the loop? We share tips, recipes, and updates to help you thrive — no spam, ever.',
                      style: TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF4CAF50).withOpacity(0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Here's what you'll get:",
                        style: TextStyle(
                          color: Color(0xFF2E7D32),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...[
                        (
                          Icons.tips_and_updates_outlined,
                          'Personalised diet tips tailored to your plan',
                        ),
                        (
                          Icons.restaurant_outlined,
                          'Healthy recipes that match your goals',
                        ),
                        (
                          Icons.stars_outlined,
                          'Exclusive app updates and early features',
                        ),
                      ].map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(item.$1,
                                  size: 16, color: const Color(0xFF4CAF50)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.$2,
                                  style: const TextStyle(
                                    color: Color(0xFF555555),
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _Label('Your Email Address'),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: const TextStyle(color: Color(0xFF1A1A1A)),
                  decoration: _inputDeco('your@email.com').copyWith(
                    prefixIcon: const Icon(Icons.mail_outline_rounded,
                        color: Color(0xFFAAAAAA), size: 20),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'We respect your privacy and will never share your email.',
                  style: TextStyle(color: Color(0xFFBBBBBB), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 24),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => onContinue(emailCtrl.text.trim()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Yes, keep me updated!',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onSkip,
                child: const Text(
                  'Skip for now',
                  style: TextStyle(
                    color: Color(0xFFAAAAAA),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
