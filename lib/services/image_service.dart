import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ImageService {
  final ImagePicker _picker = ImagePicker();

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Pick an image from [source], crop it to a 1:1 square, compress to
  /// 512×512 JPEG @70%, save it to the app documents directory and return
  /// a **relative** path (e.g. `meal_images/meal_123.jpg`).
  /// Returns null if the user cancels any step.
  Future<String?> pickCropAndSave(
    BuildContext context,
    ImageSource source,
  ) async {
    // Step 1 – pick
    final XFile? picked = await _picker.pickImage(
      source: source,
      imageQuality: 100,
    );
    if (picked == null) return null;

    // Step 2 – crop (1:1 locked)
    final CroppedFile? cropped = await _cropToSquare(context, picked.path);
    if (cropped == null) return null;

    // Step 3 – compress & save; returns relative path
    final result = await _compressAndSave(cropped.path);

    // Delete the cropped temp file
    try {
      final tmp = File(cropped.path);
      if (await tmp.exists()) await tmp.delete();
    } catch (_) {}

    return result;
  }

  /// Resolve a stored path (relative or legacy absolute) to an absolute path.
  Future<String> absolutePath(String storedPath) async {
    if (p.isAbsolute(storedPath)) return storedPath;
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, storedPath);
  }

  /// Delete a meal image file. Accepts a relative or absolute path.
  Future<void> deleteImage(String imagePath) async {
    final abs = await absolutePath(imagePath);
    final file = File(abs);
    if (await file.exists()) {
      await file.delete();
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<CroppedFile?> _cropToSquare(
    BuildContext context,
    String sourcePath,
  ) async {
    return ImageCropper().cropImage(
      sourcePath: sourcePath,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Meal Photo',
          toolbarColor: const Color(0xFF1B1B1B),
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: const Color(0xFF4CAF50),
          backgroundColor: const Color(0xFF121212),
          lockAspectRatio: true,
          initAspectRatio: CropAspectRatioPreset.square,
          hideBottomControls: false,
          showCropGrid: true,
        ),
        IOSUiSettings(
          title: 'Crop Meal Photo',
          aspectRatioLockEnabled: true,
          aspectRatioPickerButtonHidden: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
  }

  /// Compress and save to documents directory.
  /// Returns a **relative** path: `meal_images/filename.jpg`
  Future<String?> _compressAndSave(String croppedPath) async {
    final dir = await getApplicationDocumentsDirectory();
    final mealImagesDir = Directory(p.join(dir.path, 'meal_images'));
    if (!await mealImagesDir.exists()) {
      await mealImagesDir.create(recursive: true);
    }

    final filename = 'meal_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final targetPath = p.join(mealImagesDir.path, filename);

    final XFile? result = await FlutterImageCompress.compressAndGetFile(
      croppedPath,
      targetPath,
      minWidth: 512,
      minHeight: 512,
      quality: 70,
      format: CompressFormat.jpeg,
    );

    if (result == null) return null;
    return p.join('meal_images', filename); // relative path
  }
}
