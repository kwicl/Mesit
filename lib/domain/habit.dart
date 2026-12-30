import 'day.dart';

enum TrackingType { yesNo, counter, duration, value }

enum FrequencyType { daily, weekdays, timesPerWeek }

/// Fréquence et cible valables à partir d'un jour donné.
///
/// Modifier une habitude ajoute une règle : le passé reste jugé avec la règle
/// en vigueur à l'époque.
class HabitRule {
  const HabitRule({
    required this.fromDay,
    required this.frequency,
    this.weekdaysMask = everyDay,
    this.timesPerWeek = 7,
    this.target = 1,
  });

  static const everyDay = 0x7F;

  /// Masque de jours : bit 0 = lundi, bit 6 = dimanche.
  static int maskOf(Iterable<int> weekdays) =>
      weekdays.fold(0, (mask, weekday) => mask | (1 << (weekday - 1)));

  final Day fromDay;
  final FrequencyType frequency;
  final int weekdaysMask;
  final int timesPerWeek;
  final double target;

  bool sameSettings(HabitRule other) =>
      frequency == other.frequency &&
      weekdaysMask == other.weekdaysMask &&
      timesPerWeek == other.timesPerWeek &&
      target == other.target;

  bool get isWeekly => frequency == FrequencyType.timesPerWeek;

  bool includes(Day day) =>
      frequency != FrequencyType.weekdays ||
      weekdaysMask & (1 << (day.weekday - 1)) != 0;
}

class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.photoKey,
    required this.category,
    required this.accentColor,
    required this.type,
    required this.startDay,
    required List<HabitRule> rules,
    this.customPhotoId,
    this.customPhotoFile,
    this.reminders = const [],
    this.unit = '',
    this.step = 1,
    this.note = '',
    this.sortOrder = 0,
  }) : assert(rules.isNotEmpty),
       rules = [...rules]..sort((a, b) => a.fromDay.compareTo(b.fromDay));

  final String id;
  final String name;
  final String photoKey;
  final String? customPhotoId;

  /// Nom du fichier de la photo personnelle.
  final String? customPhotoFile;
  final String category;
  final int accentColor;
  final TrackingType type;
  final Day startDay;
  final List<HabitRule> rules;
  final String unit;

  /// Quantité ajoutée par un appui, pour un compteur.
  final double step;
  final String note;
  final int sortOrder;

  /// Heures de rappel, en minutes depuis minuit. Seuls les jours prévus sonnent.
  final List<int> reminders;

  HabitRule ruleOn(Day day) =>
      rules.lastWhere((r) => r.fromDay <= day, orElse: () => rules.first);
}
