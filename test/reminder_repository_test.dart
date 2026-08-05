import 'package:contract_beast/data/db/app_database.dart';
import 'package:contract_beast/data/repositories/event_repository.dart';
import 'package:contract_beast/data/repositories/pet_repository.dart';
import 'package:contract_beast/data/repositories/reminder_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ReminderRepository reminders;
  late EventRepository events;
  late PetRepository pets;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    reminders = ReminderRepository(db);
    events = EventRepository(db);
    pets = PetRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('complete advances next due by interval', () async {
    await db.customSelect('SELECT 1').get();
    final petId = await pets.create(name: '小青', species: 'snake');
    final id = await reminders.create(
      petId: petId,
      eventTypeCode: 'feed',
      intervalDays: 5,
      nextDueDate: DateTime(2026, 8, 1),
    );
    await reminders.advanceAfterComplete(id, fromDate: DateTime(2026, 8, 1));
    final row = await reminders.getById(id);
    expect(dateOnly(row!.nextDueDate), DateTime(2026, 8, 6));
  });

  test('matching event advances without requiring complete button', () async {
    await db.customSelect('SELECT 1').get();
    final petId = await pets.create(name: '小青', species: 'snake');
    final id = await reminders.create(
      petId: petId,
      eventTypeCode: 'feed',
      intervalDays: 5,
      nextDueDate: DateTime(2026, 8, 1),
    );
    await events.create(
      petId: petId,
      eventTypeCode: 'feed',
      occurredAt: DateTime(2026, 8, 2, 10),
      summary: '老鼠',
    );
    final advanced = await reminders.advanceMatchingEvent(
      petId: petId,
      eventTypeCode: 'feed',
      occurredAt: DateTime(2026, 8, 2, 10),
    );
    expect(advanced, contains(id));
    final row = await reminders.getById(id);
    expect(dateOnly(row!.nextDueDate), DateTime(2026, 8, 7));
  });

  test('snooze one day hides from today due list', () async {
    await db.customSelect('SELECT 1').get();
    final petId = await pets.create(name: '小青', species: 'snake');
    final today = dateOnly(DateTime.now());
    final id = await reminders.create(
      petId: petId,
      eventTypeCode: 'feed',
      intervalDays: 5,
      nextDueDate: today.subtract(const Duration(days: 1)),
    );
    await reminders.snoozeOneDay(id);
    final due = await reminders.dueOnOrBefore(today);
    expect(due.any((e) => e.reminder.id == id), isFalse);
  });

  test('snooze moves effective reminder day to tomorrow', () async {
    await db.customSelect('SELECT 1').get();
    final petId = await pets.create(name: '小青', species: 'snake');
    final today = dateOnly(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final id = await reminders.create(
      petId: petId,
      eventTypeCode: 'feed',
      intervalDays: 5,
      nextDueDate: today,
    );
    expect(effectiveReminderDay((await reminders.getById(id))!), today);
    await reminders.snoozeOneDay(id);
    final row = await reminders.getById(id);
    expect(effectiveReminderDay(row!), tomorrow);
    expect(dateOnly(row.nextDueDate), today);
  });
}
