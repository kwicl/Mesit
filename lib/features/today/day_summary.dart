import 'package:material_ui/material_ui.dart';

import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../domain/score.dart';
import '../../shared/panel.dart';

class DaySummary extends StatelessWidget {
  const DaySummary({
    required this.histories,
    required this.day,
    required this.today,
    super.key,
  });

  final List<HabitHistory> histories;
  final Day day;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final progress = dayProgress(histories, day);
    final score = globalScore(histories, today);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Résumé du jour', style: text.titleMedium),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Metric(
                value: progress == null ? '–' : '${(progress * 100).round()} %',
                label: 'Avancement',
              ),
              _Metric(
                value:
                    '${histories.where((h) => h.entryOn(day).isRest).length}',
                label: 'Repos',
              ),
              _Metric(
                value: score == null ? '–' : '$score/100',
                label: 'Score, 7 jours',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: text.headlineMedium),
          ),
          const SizedBox(height: 2),
          Text(label, style: text.labelSmall),
        ],
      ),
    );
  }
}
