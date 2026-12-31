import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../domain/habit.dart';
import '../services/photo_store.dart';

/// Photo personnelle de l'habitude, sinon celle de la bibliothèque.
class HabitPhoto extends ConsumerWidget {
  HabitPhoto({required Habit habit, super.key})
    : photoKey = habit.photoKey,
      customFile = habit.customPhotoFile,
      accentColor = habit.accentColor;

  const HabitPhoto.of({
    required this.photoKey,
    required this.accentColor,
    this.customFile,
    super.key,
  });

  final String photoKey;
  final String? customFile;
  final int accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = customFile;
    final inline = file != null && PhotoStore.isInline(file);
    final folder = file == null || inline
        ? null
        : ref.watch(photoDirectoryProvider).value;
    final fallback = ClipRect(
      child: CustomPaint(
        painter: _PlaceholderPainter(
          Color.lerp(Color(accentColor), Colors.white, 0.5)!,
        ),
        child: const SizedBox.expand(),
      ),
    );
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Décode à la taille affichée : moins de mémoire, défilement fluide.
          final width =
              (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                  .round();
          final ImageProvider source = inline
              ? NetworkImage(file)
              : file != null && folder != null
              ? FileImage(File('${folder.path}/$file'))
              : AssetImage('assets/photos/$photoKey.jpg');
          return Image(
            image: ResizeImage(source, width: width.clamp(1, 1440)),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            // Le fichier d'une photo personnelle peut manquer sur cet appareil.
            errorBuilder: (_, _, _) => file == null
                ? fallback
                : HabitPhoto.of(photoKey: photoKey, accentColor: accentColor),
          );
        },
      ),
    );
  }
}

/// Remplace une photo illisible. Paysage abstrait : un ciel, un astre, une colline.
class _PlaceholderPainter extends CustomPainter {
  const _PlaceholderPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    Color mix(Color other, double t) => Color.lerp(color, other, t)!;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = color)
      ..drawCircle(
        Offset(size.width * 0.34, size.height * 0.34),
        size.shortestSide * 0.2,
        Paint()..color = mix(Colors.white, 0.45),
      )
      ..drawOval(
        Rect.fromLTWH(
          -size.width * 0.35,
          size.height * 0.5,
          size.width * 1.3,
          size.height,
        ),
        Paint()..color = mix(const Color(0xFF10231D), 0.14),
      )
      ..drawOval(
        Rect.fromLTWH(
          size.width * 0.3,
          size.height * 0.62,
          size.width * 1.2,
          size.height,
        ),
        Paint()..color = mix(const Color(0xFF10231D), 0.26),
      );
  }

  @override
  bool shouldRepaint(_PlaceholderPainter old) => old.color != color;
}
