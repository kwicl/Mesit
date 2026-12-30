import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Photos personnelles, copiées dans le dossier privé de l'app.
///
/// Le navigateur n'a pas de dossier privé : la photo y devient une adresse
/// `data:`, gardée en base à la place du nom de fichier.
class PhotoStore {
  static const _maxSize = kIsWeb ? 960.0 : 1440.0;

  final _picker = ImagePicker();

  bool get hasCamera => _picker.supportsImageSource(ImageSource.camera);

  static Future<Directory> directory() async {
    final support = await getApplicationSupportDirectory();
    return Directory(p.join(support.path, 'photos')).create(recursive: true);
  }

  static bool isInline(String file) => file.startsWith('data:');

  /// Nom du fichier copié, ou null si l'utilisateur annule.
  Future<String?> pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: _maxSize,
      maxHeight: _maxSize,
      imageQuality: 85,
    );
    if (picked == null) return null;
    if (kIsWeb) {
      return Uri.dataFromBytes(
        await picked.readAsBytes(),
        mimeType: picked.mimeType ?? 'image/jpeg',
      ).toString();
    }
    final extension = p.extension(picked.name).toLowerCase();
    final name =
        '${const Uuid().v4()}${extension.isEmpty ? '.jpg' : extension}';
    final folder = await directory();
    await File(p.join(folder.path, name))
        .writeAsBytes(await picked.readAsBytes(), flush: true);
    return name;
  }
}
