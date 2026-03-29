import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class StorageHelper {
  static Future<void> safeDeleteImage(String? imageUrl) async {
    final url = (imageUrl ?? '').trim();
    if (url.isEmpty) return;

    try {
      await FirebaseStorage.instance.refFromURL(url).delete();
      debugPrint('Storage image deleted: $url');
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') {
        debugPrint('Storage image already missing: $url');
        return;
      }
      debugPrint('Storage delete skipped: ${e.code} ${e.message}');
    } catch (e) {
      debugPrint('Storage delete skipped: $e');
    }
  }
}
