import 'package:material_ui/material_ui.dart';

class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({required this.title, required this.phase, super.key});

  final String title;
  final int phase;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text.headlineMedium),
          const SizedBox(height: 8),
          Text('Écran prévu en phase $phase', style: text.bodyMedium),
        ],
      ),
    );
  }
}
