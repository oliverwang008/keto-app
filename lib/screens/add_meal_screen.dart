import 'dart:async';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../providers/meal_provider.dart';
import '../services/image_service.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/user_profile_service.dart';
import 'package:in_app_review/in_app_review.dart';

class AddMealScreen extends StatefulWidget {
  final DateTime selectedDate;
  const AddMealScreen({super.key, required this.selectedDate});

  @override
  State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  final _imageService = ImageService();
  final _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  String? _imageRelPath; // relative path stored in DB
  String? _imageAbsPath; // absolute path used for display and API
  late DateTime _mealTime;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final d = widget.selectedDate;
    _mealTime = DateTime(d.year, d.month, d.day, now.hour, now.minute);
  }
  bool _isSaving = false;
  bool _isDescribing = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Add Meal'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Image picker ─────────────────────────────────────────────
              _ImagePickerArea(
                imagePath: _imageAbsPath,
                isDescribing: _isDescribing,
                onPickCamera: () => _pickImage(ImageSource.camera),
                onPickGallery: () => _pickImage(ImageSource.gallery),
              ),

              const SizedBox(height: 24),

              // ── Meal time ────────────────────────────────────────────────
              _SectionLabel(label: 'Meal Time'),
              const SizedBox(height: 8),
              _TimePickerField(
                mealTime: _mealTime,
                onChanged: (dt) => setState(() => _mealTime = dt),
              ),

              const SizedBox(height: 20),

              // ── Description ──────────────────────────────────────────────
              Row(
                children: [
                  const _SectionLabel(label: 'Description (feel free to edit)'),
                  const Spacer(),
                  if (_imageAbsPath != null)
                    GestureDetector(
                      onTap: () { if (!_isDescribing) _describePhoto(); },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _isDescribing
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: Color(0xFF4CAF50),
                                    ),
                                  )
                                : const Icon(Icons.auto_awesome,
                                    color: Color(0xFF4CAF50), size: 13),
                            const SizedBox(width: 5),
                            Text(
                              _isDescribing ? 'Analysing…' : 'AI Describe',
                              style: const TextStyle(
                                color: Color(0xFF4CAF50),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                style: const TextStyle(color: Color(0xFF1A1A1A)),
                minLines: 6,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText:
                      'e.g. Grilled chicken breast with steamed broccoli…',
                  hintStyle: const TextStyle(color: Color(0xFFBBBBBB)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: Color(0xFFE0E0E0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: Color(0xFFE0E0E0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF4CAF50), width: 1.5),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Colors.redAccent, width: 1.5),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Colors.redAccent, width: 1.5),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter a meal description';
                  }
                  if (v.trim().length < 5) {
                    return 'Description is too short';
                  }
                  return null;
                },
              ),


              const SizedBox(height: 10),

              Text(
                'Description is required. Add a photo to let AI auto-fill it for you.',
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),

              const SizedBox(height: 32),

              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(_isSaving ? 'Saving…' : 'Save Meal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _pickImage(ImageSource source) async {
    try {
      final relPath = await _imageService.pickCropAndSave(context, source);
      if (relPath != null && mounted) {
        final absPath = await _imageService.absolutePath(relPath);
        setState(() {
          _imageRelPath = relPath;
          _imageAbsPath = absPath;
          _descriptionController.clear();
        });
        await _describePhoto();
        // Request App Store review after the user takes their very first photo
        final totalMeals = await DatabaseService().getTotalMealCount();
        if (totalMeals == 0) {
          final inAppReview = InAppReview.instance;
          if (await inAppReview.isAvailable()) {
            await inAppReview.requestReview();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image error: $e')),
        );
      }
    }
  }

  Future<void> _describePhoto() async {
    if (_imageAbsPath == null) return;
    setState(() => _isDescribing = true);
    try {
      final profile = await UserProfileService().loadProfile();
      final unitSystem = profile?.unitSystem ?? 'metric';
      final description = await _apiService.describeImage(_imageAbsPath!, unitSystem: unitSystem);
      if (mounted) {
        _descriptionController.text = description;
      }
    } on RateLimitException {
      if (mounted) _showRateLimitDialog();
    } on TimeoutException catch (_) {
      if (mounted) _showAiUnavailableDialog();
    } catch (_) {
      if (mounted) _showAiUnavailableDialog();
    } finally {
      if (mounted) setState(() => _isDescribing = false);
    }
  }

  void _showRateLimitDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Too Many Requests',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: const Text(
          'You\'ve reached the limit of 200 AI requests in 24 hours. Please try again later.',
          style: TextStyle(color: Color(0xFF666666), fontSize: 14, height: 1.4),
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
              child: const Text('OK'),
            ),
          ),
        ],
      ),
    );
  }

  void _showAiUnavailableDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Service Temporarily Unavailable',
          style: TextStyle(
            color: Color(0xFF1A1A1A),
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: const Text(
          'AI description is temporarily unavailable. Please try again later or write the description manually.',
          style: TextStyle(color: Color(0xFF666666), fontSize: 14, height: 1.4),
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
              child: const Text('OK'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imageRelPath == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'No Photo Added',
            style: TextStyle(
              color: Color(0xFF1A1A1A),
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          content: const Text(
            'You haven\'t added a photo for this meal. Continue saving without a photo?',
            style: TextStyle(
              color: Color(0xFF666666),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF555555),
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Add Photo',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Continue',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isSaving = true);

    try {
      final meal = Meal(
        imagePath: _imageRelPath, // null if no photo — that's fine
        mealTime: _mealTime,
        description: _descriptionController.text.trim(),
      );

      final provider = context.read<MealProvider>();
      await provider.addMeal(meal);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Meal saved! Nutrition is being fetched in background…'),
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving meal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF555555),
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
    );
  }
}

class _ImagePickerArea extends StatelessWidget {
  final String? imagePath;
  final bool isDescribing;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;

  const _ImagePickerArea({
    required this.imagePath,
    required this.isDescribing,
    required this.onPickCamera,
    required this.onPickGallery,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: imagePath == null
              ? const Color(0xFFE8F5E9)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: imagePath == null
                ? const Color(0xFF81C784).withOpacity(0.5)
                : const Color(0xFFE0E0E0),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: imagePath != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(imagePath!), fit: BoxFit.cover),
                  // Describing overlay
                  if (isDescribing)
                    Container(
                      color: Colors.black.withOpacity(0.45),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                          SizedBox(height: 14),
                          Text(
                            'AI is analysing your meal…',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!isDescribing)
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _PickerButton(
                            icon: Icons.camera_alt,
                            label: 'Camera',
                            onTap: onPickCamera,
                          ),
                          const SizedBox(width: 8),
                          _PickerButton(
                            icon: Icons.photo_library,
                            label: 'Gallery',
                            onTap: onPickGallery,
                          ),
                        ],
                      ),
                    ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    color: Color(0xFF81C784),
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Add Meal Photo',
                    style: TextStyle(
                      color: Color(0xFF555555),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEEEE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Optional',
                      style: TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'AI will auto-describe your meal',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _PickerButton(
                        icon: Icons.camera_alt,
                        label: 'Camera',
                        onTap: onPickCamera,
                      ),
                      const SizedBox(width: 16),
                      _PickerButton(
                        icon: Icons.photo_library,
                        label: 'Gallery',
                        onTap: onPickGallery,
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF4CAF50),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4CAF50).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimePickerField extends StatelessWidget {
  final DateTime mealTime;
  final ValueChanged<DateTime> onChanged;

  const _TimePickerField({
    required this.mealTime,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = DateFormat('h:mm a').format(mealTime);

    return GestureDetector(
      onTap: () => _pick(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.schedule, color: Color(0xFF4CAF50), size: 20),
            const SizedBox(width: 12),
            Text(
              formatted,
              style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 14),
            ),
            const Spacer(),
            const Icon(Icons.edit_outlined,
                color: Color(0xFF4CAF50), size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    DateTime picked = mealTime;
    bool confirmed = false;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SizedBox(
        height: 300,
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel',
                        style: TextStyle(color: Color(0xFF888888))),
                  ),
                  const Text('Meal Time',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF1A1A1A))),
                  TextButton(
                    onPressed: () {
                      confirmed = true;
                      Navigator.pop(ctx);
                    },
                    child: const Text('Done',
                        style: TextStyle(
                            color: Color(0xFF4CAF50),
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: mealTime,
                use24hFormat: false,
                onDateTimeChanged: (dt) => picked = dt,
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed) {
      onChanged(DateTime(mealTime.year, mealTime.month, mealTime.day,
          picked.hour, picked.minute));
    }
  }
}
