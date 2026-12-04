import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/assistant_reminder.dart';

part 'reminders_database.g.dart';

@DataClassName('ReminderRow')
class Reminders extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Reminders])
class RemindersDatabase extends _$RemindersDatabase {
  RemindersDatabase(super.executor);

  RemindersDatabase.open() : super(driftDatabase(name: 'dhinadts_reminders'));

  @override
  int get schemaVersion => 1;

  Future<List<ReminderRow>> loadReminderRows() => (select(
    reminders,
  )..orderBy([(row) => OrderingTerm.asc(row.dueAt)])).get();

  Future<void> saveReminder(AssistantReminder reminder) =>
      into(reminders).insertOnConflictUpdate(
        RemindersCompanion.insert(
          id: reminder.id,
          title: reminder.title,
          dueAt: Value(reminder.dueAt),
          done: Value(reminder.done),
        ),
      );

  Future<void> deleteReminder(String id) =>
      (delete(reminders)..where((row) => row.id.equals(id))).go();
}
