import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// What happened when the player tried to share.
enum ShareOutcome {
  /// The player picked an app or action.
  shared,

  /// The player closed the share sheet.
  dismissed,

  /// Android does not say what the player picked (most devices).
  unknown,

  /// Sharing failed; nothing was sent.
  failed,
}

/// What happened when saving the card image.
enum SaveOutcome { saved, unsupported, failed }

/// Sharing and saving result images. An interface so tests can fake the
/// platform side (share sheet, gallery) and its errors.
abstract class ShareService {
  /// Opens the system share sheet with the PNG card and [text].
  Future<ShareOutcome> shareImage(Uint8List png, {required String text, required String fileName});

  /// Opens the system share sheet with [text] only.
  Future<ShareOutcome> shareText(String text);

  /// Whether this device can save images to the gallery (Android 10+).
  Future<bool> canSaveImage();

  /// Saves the PNG to Pictures/Brain Battle (Android 10+, no permission).
  Future<SaveOutcome> saveImage(Uint8List png, {required String fileName});
}

/// share_plus for the Android share sheet; a small platform channel in
/// `MainActivity.kt` for saving to the gallery through MediaStore.
class PlatformShareService implements ShareService {
  const PlatformShareService();

  static const _gallery = MethodChannel('com.inodes.brainbattle/gallery');

  static ShareOutcome _map(ShareResult r) => switch (r.status) {
    ShareResultStatus.success => ShareOutcome.shared,
    ShareResultStatus.dismissed => ShareOutcome.dismissed,
    ShareResultStatus.unavailable => ShareOutcome.unknown,
  };

  @override
  Future<ShareOutcome> shareImage(
    Uint8List png, {
    required String text,
    required String fileName,
  }) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: text,
          files: [XFile.fromData(png, mimeType: 'image/png', name: fileName)],
          fileNameOverrides: [fileName],
        ),
      );
      return _map(result);
    } on Object catch (e) {
      debugPrint('Share failed: $e');
      return ShareOutcome.failed;
    }
  }

  @override
  Future<ShareOutcome> shareText(String text) async {
    try {
      return _map(await SharePlus.instance.share(ShareParams(text: text)));
    } on Object catch (e) {
      debugPrint('Share failed: $e');
      return ShareOutcome.failed;
    }
  }

  @override
  Future<bool> canSaveImage() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _gallery.invokeMethod<bool>('canSave') ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<SaveOutcome> saveImage(Uint8List png, {required String fileName}) async {
    if (!await canSaveImage()) return SaveOutcome.unsupported;
    try {
      final uri = await _gallery.invokeMethod<String>('savePng', {'bytes': png, 'name': fileName});
      return uri == null ? SaveOutcome.failed : SaveOutcome.saved;
    } on Object catch (e) {
      debugPrint('Save failed: $e');
      return SaveOutcome.failed;
    }
  }
}
