import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stores profile photographs inside application-controlled local storage
/// (`<appDocuments>/profile_photos/`) so paths remain valid offline.
abstract interface class ProfilePhotoStorage {
  Future<String> savePhotoForUser(String userId, String sourceFilePath);
  Future<void> deletePhotoIfManaged(String? photoPath);
}

class LocalProfilePhotoStorage implements ProfilePhotoStorage {
  const LocalProfilePhotoStorage();

  @override
  Future<String> savePhotoForUser(String userId, String sourceFilePath) async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory photosDir = Directory(p.join(docs.path, 'profile_photos'));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    final String ext = p.extension(sourceFilePath).isEmpty
        ? '.jpg'
        : p.extension(sourceFilePath);
    final String fileName =
        '${userId}_${DateTime.now().toUtc().millisecondsSinceEpoch}$ext';
    final String destPath = p.join(photosDir.path, fileName);

    final File copied = await File(sourceFilePath).copy(destPath);
    return copied.path;
  }

  @override
  Future<void> deletePhotoIfManaged(String? photoPath) async {
    if (photoPath == null || photoPath.trim().isEmpty) {
      return;
    }
    final Directory docs = await getApplicationDocumentsDirectory();
    final String managedPrefix = p.join(docs.path, 'profile_photos');
    if (photoPath.startsWith(managedPrefix)) {
      final File file = File(photoPath);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
