import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/habit.dart';
import '../../domain/photo_library.dart';
import '../../shared/format.dart';
import '../../shared/habit_photo.dart';
import '../../shared/page_scaffold.dart';
import '../../shared/panel.dart';

const _categories = [
  'Santé',
  'Sport',
  'Esprit',
  'Travail',
  'Maison',
  'Proches',
];

const _accents = {
  0xFF0B6B4C: 'Vert',
  0xFF2F6FA8: 'Bleu',
  0xFF5B55B5: 'Indigo',
  0xFF8C4A86: 'Prune',
  0xFFB8476A: 'Rose',
  0xFFB1502F: 'Brique',
  0xFF946200: 'Ocre',
  0xFF52636E: 'Ardoise',
};

const _typeLabels = {
  TrackingType.yesNo: 'Oui / non',
  TrackingType.counter: 'Compteur',
  TrackingType.duration: 'Durée',
  TrackingType.value: 'Valeur',
};

/// Création, ou modification quand [habitId] est donné.
class HabitEditorScreen extends ConsumerStatefulWidget {
  const HabitEditorScreen({this.habitId, super.key});

  final String? habitId;

  @override
  ConsumerState<HabitEditorScreen> createState() => _HabitEditorScreenState();
}

class _HabitEditorScreenState extends ConsumerState<HabitEditorScreen> {
  late final Habit? _original = widget.habitId == null
      ? null
      : ref.read(habitProvider(widget.habitId!))?.habit;
  late final HabitRule? _rule = _original?.ruleOn(ref.read(todayProvider));

  late final _name = TextEditingController(text: _original?.name);
  late final _target = TextEditingController(text: _plain(_rule?.target ?? 8));
  late final _step = TextEditingController(text: _plain(_original?.step ?? 1));
  late final _unit = TextEditingController(text: _original?.unit ?? 'verres');
  late final _note = TextEditingController(text: _original?.note);

  late TrackingType _type = _original?.type ?? TrackingType.yesNo;
  late FrequencyType _frequency = _rule?.frequency ?? FrequencyType.daily;
  late int _mask = _rule?.weekdaysMask ?? HabitRule.everyDay;
  late int _times = _rule?.timesPerWeek == null || _rule!.timesPerWeek > 6
      ? 3
      : _rule.timesPerWeek;
  late String _category = _original?.category ?? _categories.first;
  late int _accent = _original?.accentColor ?? _accents.keys.first;
  late String _photoKey = _original?.photoKey ?? defaultPhotoKey;
  late String? _photoFile = _original?.customPhotoFile;
  late List<int> _reminders = [...?_original?.reminders];

  /// Une photo choisie à la main n'est plus remplacée par la suggestion.
  late bool _photoChosen = _original != null;
  String? _nameError;
  String? _targetError;
  bool _saving = false;

  static String _plain(double value) => value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceFirst('.', ',');

  @override
  void dispose() {
    for (final controller in [_name, _target, _step, _unit, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onName(String name) => setState(() {
    _nameError = null;
    if (!_photoChosen) _photoKey = suggestPhoto(name) ?? defaultPhotoKey;
  });

  void _setType(TrackingType type) => setState(() {
    _type = type;
    _targetError = null;
    switch (type) {
      case TrackingType.yesNo:
        break;
      case TrackingType.counter:
        _target.text = '8';
        _unit.text = 'verres';
      case TrackingType.duration:
        _target.text = '30';
        _unit.text = 'min';
      case TrackingType.value:
        _target.text = '5';
        _unit.text = 'km';
    }
  });

  Future<void> _save() async {
    final name = _name.text.trim();
    final target = _type == TrackingType.yesNo
        ? 1.0
        : parseNumber(_target.text) ?? 0;
    setState(() {
      _nameError = name.isEmpty ? 'Donne un nom à l’habitude' : null;
      _targetError = target > 0 ? null : 'Plus que 0';
    });
    if (_nameError != null || _targetError != null || _saving) return;
    setState(() => _saving = true);

    final repository = ref.read(habitRepositoryProvider);
    final today = ref.read(todayProvider);
    final original = _original;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = _photoFile;
      final photoId = file == null
          ? null
          : file == original?.customPhotoFile
          ? original!.customPhotoId
          : await repository.addPhoto(file);
      final step = parseNumber(_step.text) ?? 1;
      final rule = HabitRule(
        fromDay: today,
        frequency: _frequency,
        weekdaysMask: _frequency == FrequencyType.weekdays
            ? _mask
            : HabitRule.everyDay,
        timesPerWeek: _frequency == FrequencyType.timesPerWeek ? _times : 7,
        target: target,
      );
      final habit = Habit(
        id: original?.id ?? const Uuid().v4(),
        name: name,
        photoKey: _photoKey,
        customPhotoId: photoId,
        customPhotoFile: file,
        category: _category,
        accentColor: _accent,
        type: _type,
        unit: _type == TrackingType.yesNo ? '' : _unit.text.trim(),
        step: step > 0 ? step : 1,
        note: _note.text.trim(),
        reminders: _reminders,
        sortOrder:
            original?.sortOrder ??
            (ref.read(historiesProvider).value ?? const []).length,
        startDay: original?.startDay ?? today,
        rules: original?.rules ?? [rule],
      );
      if (original == null) {
        await repository.createHabit(habit);
      } else {
        await repository.updateHabit(habit, rule, today);
      }
      router.leave();
      if (_reminders.isNotEmpty &&
          !await ref.read(reminderServiceProvider).requestPermission()) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Rappels muets : autorise les notifications dans les réglages '
              'de l’appareil.',
            ),
          ),
        );
      }
    } on Exception {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Habitude non enregistrée. Réessaie.')),
      );
    }
  }

  Future<void> _choosePhoto() async {
    final choice = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PhotoPicker(
        selected: _photoFile == null ? _photoKey : null,
        accent: _accent,
      ),
    );
    if (choice != null && mounted) {
      setState(() {
        _photoChosen = true;
        _photoKey = choice.key ?? _photoKey;
        _photoFile = choice.file;
      });
    }
  }

  Future<void> _addReminder() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (time == null) return;
    final minute = time.hour * 60 + time.minute;
    setState(() => _reminders = {..._reminders, minute}.toList()..sort());
  }

  Future<void> _newCategory() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CategoryDialog(),
    );
    if (name != null && name.isNotEmpty) setState(() => _category = name);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final categories = {
      ..._categories,
      for (final h in ref.watch(historiesProvider).value ?? const [])
        h.habit.category as String,
      _category,
    };
    return PageScaffold(
      title: _original == null ? 'Nouvelle habitude' : 'Modifier l’habitude',
      bottom: FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_original == null ? 'Créer l’habitude' : 'Enregistrer'),
      ),
      children: [
        _photoButton(text),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          autofocus: _original == null,
          textCapitalization: TextCapitalization.sentences,
          onChanged: _onName,
          decoration: InputDecoration(
            labelText: 'Nom',
            hintText: 'Lecture, gym, boire de l’eau…',
            errorText: _nameError,
          ),
        ),
        if (_original == null) ...[
          const _Label('Suivi'),
          _chips(
            TrackingType.values,
            (type) => _typeLabels[type]!,
            _type,
            _setType,
          ),
        ],
        if (_type != TrackingType.yesNo) _targetFields(),
        const _Label('Fréquence'),
        _chips(
          FrequencyType.values,
          (frequency) => switch (frequency) {
            FrequencyType.daily => 'Tous les jours',
            FrequencyType.weekdays => 'Jours choisis',
            FrequencyType.timesPerWeek => 'X fois par semaine',
          },
          _frequency,
          (frequency) => setState(() => _frequency = frequency),
        ),
        if (_frequency == FrequencyType.weekdays) _weekdays(),
        if (_frequency == FrequencyType.timesPerWeek) _timesPerWeek(text),
        const _Label('Catégorie'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in categories)
              ChoiceChip(
                label: Text(category),
                selected: category == _category,
                onSelected: (_) => setState(() => _category = category),
              ),
            ActionChip(
              avatar: const Icon(Icons.add_rounded),
              label: const Text('Autre'),
              onPressed: _newCategory,
            ),
          ],
        ),
        const _Label('Couleur'),
        _colors(),
        // Un navigateur ne peut pas programmer de notification locale.
        if (!kIsWeb) ...[
          const _Label('Rappels'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final minute in _reminders)
                InputChip(
                  label: Text(formatMinute(minute)),
                  deleteButtonTooltipMessage: 'Retirer ce rappel',
                  onDeleted: () => setState(
                    () => _reminders = [
                      for (final m in _reminders)
                        if (m != minute) m,
                    ],
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_alarm_rounded),
                label: const Text('Ajouter un rappel'),
                onPressed: _addReminder,
              ),
            ],
          ),
        ],
        const _Label('Note'),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Pourquoi cette habitude compte',
          ),
        ),
      ],
    );
  }

  Widget _photoButton(TextTheme text) => Semantics(
    button: true,
    label: 'Changer la photo',
    excludeSemantics: true,
    onTap: _choosePhoto,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            HabitPhoto.of(
              photoKey: _photoKey,
              customFile: _photoFile,
              accentColor: _accent,
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: _choosePhoto),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: IgnorePointer(
                child: Panel(
                  radius: AppRadius.control,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text('Changer la photo', style: text.labelLarge),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _targetFields() {
    final numbers = [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))];
    const keyboard = TextInputType.numberWithOptions(decimal: true);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _target,
              keyboardType: keyboard,
              inputFormatters: numbers,
              decoration: InputDecoration(
                labelText: 'Cible par jour',
                errorText: _targetError,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _unit,
              // Le minuteur compte en minutes.
              enabled: _type != TrackingType.duration,
              decoration: const InputDecoration(labelText: 'Unité'),
            ),
          ),
          if (_type == TrackingType.counter) ...[
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _step,
                keyboardType: keyboard,
                inputFormatters: numbers,
                decoration: const InputDecoration(labelText: 'Par appui'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weekdays() => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (index, label) in const [
          'lun.',
          'mar.',
          'mer.',
          'jeu.',
          'ven.',
          'sam.',
          'dim.',
        ].indexed)
          FilterChip(
            label: Text(label),
            showCheckmark: false,
            selected: _mask & (1 << index) != 0,
            onSelected: (_) {
              final next = _mask ^ (1 << index);
              // Au moins un jour reste choisi.
              if (next != 0) setState(() => _mask = next);
            },
          ),
      ],
    ),
  );

  Widget _timesPerWeek(TextTheme text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        IconButton.filledTonal(
          tooltip: 'Moins',
          onPressed: _times > 1 ? () => setState(() => _times--) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('$_times fois par semaine', style: text.titleMedium),
        ),
        IconButton.filledTonal(
          tooltip: 'Plus',
          onPressed: _times < 6 ? () => setState(() => _times++) : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    ),
  );

  Widget _colors() => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      for (final MapEntry(key: color, value: label) in _accents.entries)
        IconButton(
          tooltip: label,
          isSelected: color == _accent,
          onPressed: () => setState(() => _accent = color),
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Color(color),
              borderRadius: BorderRadius.circular(12),
            ),
            child: color == _accent
                ? const Icon(Icons.check_rounded, color: Colors.white)
                : null,
          ),
        ),
    ],
  );
}

Widget _chips<T>(
  List<T> values,
  String Function(T) label,
  T selected,
  ValueChanged<T> onSelected,
) => Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    for (final value in values)
      ChoiceChip(
        label: Text(label(value)),
        selected: value == selected,
        onSelected: (_) => onSelected(value),
      ),
  ],
);

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog();

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nouvelle catégorie'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 24,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => _submit(),
      decoration: const InputDecoration(labelText: 'Nom de la catégorie'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Ajouter')),
    ],
  );
}

/// Photo de la bibliothèque ([key]) ou fichier personnel ([file]).
class _PhotoChoice {
  const _PhotoChoice({this.key, this.file});

  final String? key;
  final String? file;
}

class _PhotoPicker extends ConsumerStatefulWidget {
  const _PhotoPicker({required this.selected, required this.accent});

  final String? selected;
  final int accent;

  @override
  ConsumerState<_PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends ConsumerState<_PhotoPicker> {
  String? _error;

  Future<void> _import(ImageSource source) async {
    try {
      final file = await ref.read(photoStoreProvider).pick(source);
      if (file != null && mounted) {
        Navigator.pop(context, _PhotoChoice(file: file));
      }
    } on Object catch (error) {
      debugPrint('Photo non importée : $error');
      if (mounted) {
        setState(
          () => _error =
              'Photo non importée. Vérifie l’accès aux photos ou à la caméra.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FractionallySizedBox(
      heightFactor: 0.85,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choisir une photo', style: text.titleLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _import(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Mes photos'),
                      ),
                      if (ref.read(photoStoreProvider).hasCamera)
                        OutlinedButton.icon(
                          onPressed: () => _import(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Appareil photo'),
                        ),
                    ],
                  ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        error,
                        style: text.bodySmall!.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 170,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.1,
              ),
              itemCount: photoLibrary.length,
              itemBuilder: (context, index) {
                final photo = photoLibrary[index];
                return Semantics(
                  selected: photo.key == widget.selected,
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.plate),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () =>
                          Navigator.pop(context, _PhotoChoice(key: photo.key)),
                      child: Column(
                        children: [
                          Expanded(
                            child: HabitPhoto.of(
                              photoKey: photo.key,
                              accentColor: widget.accent,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              photo.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall!.copyWith(
                                color: photo.key == widget.selected
                                    ? AppColors.green
                                    : AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
