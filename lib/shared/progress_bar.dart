import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// Barre de progression animée.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    required this.progress,
    this.height = 5,
    this.color = AppColors.green,
    super.key,
  });

  final double progress;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: progress.clamp(0, 1)),
    duration: AppMotion.of(context, AppMotion.slow),
    curve: Curves.easeOutCubic,
    builder: (_, value, _) => SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BarPainter(value, color)),
    ),
  );
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.progress, this.color);

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = AppColors.track,
    );
    if (progress == 0) return;
    // Jamais plus étroite que haute, pour garder des bouts ronds.
    final width = (size.width * progress).clamp(size.height, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & Size(width, size.height), radius),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.progress != progress || old.color != color;
}
