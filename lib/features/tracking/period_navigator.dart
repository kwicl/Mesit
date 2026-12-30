import 'package:material_ui/material_ui.dart';

import '../../domain/day.dart';
import '../../domain/period.dart';
import '../../shared/format.dart';

/// Période affichée, avec flèches. Le futur n'est pas accessible.
class PeriodNavigator extends StatelessWidget {
  const PeriodNavigator({
    required this.period,
    required this.today,
    required this.onChanged,
    super.key,
  });

  final Period period;
  final Day today;
  final ValueChanged<Period> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Période précédente',
        onPressed: () => onChanged(period.previous),
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Expanded(
        child: Text(
          periodLabel(period),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      IconButton(
        tooltip: 'Période suivante',
        onPressed: period.next.first <= today
            ? () => onChanged(period.next)
            : null,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );
}
