import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder_plan.dart';

/// Notifications locales : rappels d'habitudes et fin de minuteur.
class ReminderService {
  static const _timerId = 1;
  static const _firstReminderId = 1000;
  static const _slots = 60;

  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<bool> _ready = _initialize();
  List<PlannedReminder>? _current;
  Future<void> _queue = Future.value();

  Future<bool> _initialize() async {
    if (kIsWeb) return false;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            // L'autorisation est demandée au premier rappel, pas au lancement.
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          windows: WindowsInitializationSettings(
            appName: 'Mesit',
            appUserModelId: 'com.mesit.mesit',
            guid: '6f0f6a2e-5b0c-4a57-9c1e-2c1f9d6f3b71',
            groupName: 'mesit',
          ),
        ),
      );
      return true;
    } on Exception catch (error) {
      debugPrint('Notifications indisponibles : $error');
      return false;
    }
  }

  /// Vrai si l'utilisateur accepte les notifications.
  Future<bool> requestPermission() async {
    if (!await _ready) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return true;
  }

  /// Remplace les rappels programmés par [reminders].
  Future<void> sync(List<PlannedReminder> reminders) =>
      _queue = _queue.then((_) => _sync(reminders));

  Future<void> _sync(List<PlannedReminder> reminders) async {
    if (listEquals(reminders, _current) || !await _ready) return;
    try {
      final previous = _current?.length ?? _slots;
      for (var i = 0; i < _slots; i++) {
        final id = _firstReminderId + i;
        if (i < previous) await _plugin.cancel(id: id);
        if (i < reminders.length) {
          final reminder = reminders[i];
          await _schedule(
            id,
            reminder.at,
            reminder.habitName,
            'C’est l’heure.',
          );
        }
      }
      _current = reminders;
    } on Exception catch (error) {
      debugPrint('Rappels non programmés : $error');
    }
  }

  Future<void> scheduleTimerEnd(DateTime at, String habitName) async {
    if (!await _ready || !at.isAfter(DateTime.now())) return;
    try {
      await _plugin.cancel(id: _timerId);
      await _schedule(_timerId, at, habitName, 'Minuteur terminé.');
    } on Exception catch (error) {
      debugPrint('Fin de minuteur non programmée : $error');
    }
  }

  Future<void> cancelTimerEnd() async {
    if (!await _ready) return;
    try {
      await _plugin.cancel(id: _timerId);
    } on Exception catch (error) {
      debugPrint('Fin de minuteur non annulée : $error');
    }
  }

  Future<void> _schedule(int id, DateTime at, String title, String body) =>
      _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        // Instant absolu, recalculé au retour dans l'app si le fuseau change.
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('reminders', 'Rappels'),
          iOS: DarwinNotificationDetails(),
          windows: WindowsNotificationDetails(),
        ),
        // Évite l'autorisation « alarmes exactes » : quelques minutes d'écart.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
}
