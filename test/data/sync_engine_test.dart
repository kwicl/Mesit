import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesit/data/database.dart';
import 'package:mesit/data/habit_repository.dart';
import 'package:mesit/data/sync_engine.dart';
import 'package:mesit/domain/day.dart';
import 'package:mesit/domain/entry.dart';
import 'package:mesit/domain/habit.dart';
import 'package:mesit/domain/habit_history.dart';

import '../support/fake_cloud.dart';
import '../support/sample_data.dart';

class Device {
  Device(this.cloud, this.now);

  final FakeCloud cloud;
  final DateTime Function() now;
  final db = AppDatabase(NativeDatabase.memory());
  late final repository = HabitRepository(db, now: now);
  late final engine = SyncEngine(db);

  Future<void> sync() => engine.sync(cloud, 'moi');

  Future<HabitHistory> habit(String id) async =>
      (await repository.loadHistories()).firstWhere((h) => h.habit.id == id);
}

void main() {
  // Chaque test ouvre volontairement deux appareils.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final today = Day(2026, 3, 5);
  var clock = DateTime.utc(2026, 3, 5, 10);
  DateTime now() => clock = clock.add(const Duration(milliseconds: 5));

  late FakeCloud cloud;
  late Device phone;
  late Device pc;

  setUp(() {
    cloud = FakeCloud(userId: 'moi');
    phone = Device(cloud, now);
    pc = Device(cloud, now);
  });
  tearDown(() async {
    await phone.db.close();
    await pc.db.close();
  });

  Future<void> syncAll() async {
    await phone.sync();
    await pc.sync();
    await phone.sync();
  }

  Future<void> expectSame() async {
    final a = await phone.repository.loadHistories();
    final b = await pc.repository.loadHistories();
    expect(b.map((h) => h.habit.id), a.map((h) => h.habit.id));
    for (var i = 0; i < a.length; i++) {
      expect(b[i].entries, a[i].entries);
      expect(b[i].habit.name, a[i].habit.name);
      expect(b[i].habit.reminders, a[i].habit.reminders);
      expect(b[i].habit.rules.length, a[i].habit.rules.length);
    }
  }

  test('un second appareil reçoit tout, au-delà d’une page', () async {
    await seedSampleData(phone.repository, today, days: 200);
    await syncAll();
    expect(cloud.tables['entries']!.length, greaterThan(500));
    expect(await pc.repository.loadHistories(), isNotEmpty);
    await expectSame();
    expect(await phone.engine.watchPending().first, 0);
    expect(await pc.engine.watchPending().first, 0);
  });

  test('saisies hors ligne des deux côtés : rien de perdu ni doublé', () async {
    await seedSampleData(phone.repository, today, days: 0);
    await syncAll();
    final start = (await phone.habit('water')).entryOn(today).value;
    await phone.repository.record('water', today, EntryKind.add, amount: 1);
    await phone.repository.record('water', today, EntryKind.add, amount: 1);
    await pc.repository.record('water', today, EntryKind.add, amount: 1);
    await syncAll();
    await syncAll();
    expect((await phone.habit('water')).entryOn(today).value, start + 3);
    await expectSame();
  });

  test('la dernière modification gagne, même envoyée en premier', () async {
    await seedSampleData(phone.repository, today, days: 0);
    await syncAll();
    Future<void> rename(Device device, String name) async {
      final h = (await device.habit('gym')).habit;
      await device.repository.updateHabit(
        Habit(
          id: h.id,
          name: name,
          photoKey: h.photoKey,
          category: h.category,
          accentColor: h.accentColor,
          type: h.type,
          startDay: h.startDay,
          rules: h.rules,
          reminders: const [480],
        ),
        h.ruleOn(today),
        today,
      );
    }

    await phone.repository.record('gym', today, EntryKind.rest);
    await rename(phone, 'Ancien');
    await rename(pc, 'Récent');
    await pc.sync();
    await syncAll();
    expect((await phone.habit('gym')).habit.name, 'Récent');
    expect((await phone.habit('gym')).habit.reminders, [480]);
    await expectSame();
  });

  test('une suppression se propage', () async {
    await seedSampleData(phone.repository, today, days: 2);
    await syncAll();
    await pc.repository.deleteHabit('gym');
    await pc.sync();
    await phone.sync();
    expect(
      (await phone.repository.loadHistories()).map((h) => h.habit.id),
      isNot(contains('gym')),
    );
    await expectSame();
  });

  test('coupure réseau : rien n’est marqué envoyé à tort', () async {
    await seedSampleData(phone.repository, today, days: 2);
    final before = await phone.engine.watchPending().first;
    cloud.offline = true;
    await expectLater(phone.sync(), throwsException);
    expect(await phone.engine.watchPending().first, before);
    cloud.offline = false;
    await syncAll();
    await expectSame();
  });

  test('une saisie faite pendant l’envoi part ensuite', () async {
    await seedSampleData(phone.repository, today, days: 0);
    var done = false;
    cloud.onPush = () async {
      if (done) return;
      done = true;
      await phone.repository.setArchived('gym', true);
    };
    await phone.sync();
    cloud.onPush = null;
    await syncAll();
    expect(cloud.tables['habits']!['gym']!['archived_at'], isNotNull);
    await expectSame();
  });

  test('un autre compte ne se mélange pas', () async {
    await seedSampleData(phone.repository, today, days: 0);
    await phone.sync();
    await expectLater(
      phone.engine.sync(cloud, 'autre'),
      throwsA(isA<OtherAccountException>()),
    );
  });
}
