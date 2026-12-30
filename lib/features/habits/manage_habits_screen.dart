import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/habit.dart';
import '../../shared/habit_photo.dart';
import '../../shared/page_scaffold.dart';
import 'habit_detail_screen.dart';

/// Ordre des habitudes et archives.
class ManageHabitsScreen extends ConsumerStatefulWidget {
  const ManageHabitsScreen({super.key});

  @override
  ConsumerState<ManageHabitsScreen> createState() => _ManageHabitsScreenState();
}

class _ManageHabitsScreenState extends ConsumerState<ManageHabitsScreen> {
  /// Ordre affiché tant que la base n'a pas répondu.
  List<Habit>? _pending;

  Future<void> _reorder(List<Habit> habits, int from, int to) async {
    final next = [...habits];
    next.insert(to, next.removeAt(from));
    setState(() => _pending = next);
    await ref.read(habitRepositoryProvider).reorder([
      for (final habit in next) habit.id,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(historiesProvider, (_, _) => setState(() => _pending = null));
    final text = Theme.of(context).textTheme;
    final habits =
        _pending ??
        [for (final h in ref.watch(historiesProvider).value ?? []) h.habit];
    final archived = ref.watch(archivedProvider).value ?? const [];
    final repository = ref.read(habitRepositoryProvider);
    return PageScaffold(
      title: 'Mes habitudes',
      actions: [
        IconButton(
          tooltip: 'Nouvelle habitude',
          onPressed: () => context.push(Routes.newHabit),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
      children: [
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: habits.length,
          onReorderItem: (from, to) => _reorder(habits, from, to),
          itemBuilder: (context, index) => _HabitRow(
            key: ValueKey(habits[index].id),
            habit: habits[index],
            onTap: () => context.push(Routes.habit(habits[index].id)),
            trailing: ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(
                  Icons.drag_handle_rounded,
                  semanticLabel: 'Déplacer',
                ),
              ),
            ),
          ),
        ),
        if (archived.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Archives', style: text.titleLarge),
          const SizedBox(height: 10),
          for (final history in archived)
            _HabitRow(
              key: ValueKey(history.habit.id),
              habit: history.habit,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () =>
                        repository.setArchived(history.habit.id, false),
                    child: const Text('Restaurer'),
                  ),
                  IconButton(
                    tooltip: 'Supprimer ${history.habit.name}',
                    onPressed: () async {
                      if (await confirmDeletion(context, history.habit.name)) {
                        await repository.deleteHabit(history.habit.id);
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.habit,
    required this.trailing,
    this.onTap,
    super.key,
  });

  final Habit habit;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.plate),
                  child: SizedBox.square(
                    dimension: 48,
                    child: HabitPhoto(habit: habit),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(habit.category, style: text.bodySmall),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
