import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Photos personnelles, copiées dans le dossier privé de l'app.
class PhotoStore {
  final _picker = ImagePicker();

  bool get hasCamera => _picker.supportsImageSource(ImageSource.camera);

  static Future<Directory> directory() async {
    final support = await getApplicationSupportDirectory();
    return Directory(p.join(support.path, 'photos')).create(recursive: true);
  }

  /// Nom du fichier copié, ou null si l'utilisateur annule.
  Future<String?> pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 1440,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final extension = p.extension(picked.name).toLowerCase();
    final name =
        '${const Uuid().v4()}${extension.isEmpty ? '.jpg' : extension}';
    final folder = await directory();
    await File(p.join(folder.path, name))
        .writeAsBytes(await picked.readAsBytes(), flush: true);
    return name;
  }
}
