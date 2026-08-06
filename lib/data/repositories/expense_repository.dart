import 'package:drift/drift.dart';

import '../db/app_database.dart';

class ExpenseWithPet {
  ExpenseWithPet({required this.expense, required this.pet});

  final Expense expense;
  final Pet pet;
}

class ExpenseRepository {
  ExpenseRepository(this._db);

  final AppDatabase _db;

  Stream<List<ExpenseWithPet>> watchAll({int? petId}) {
    final query = _db.select(_db.expenses).join([
      innerJoin(_db.pets, _db.pets.id.equalsExp(_db.expenses.petId)),
    ]);
    if (petId != null) {
      query.where(_db.expenses.petId.equals(petId));
    }
    query.orderBy([OrderingTerm.desc(_db.expenses.occurredAt)]);
    return query.watch().map((rows) {
      return rows
          .map(
            (row) => ExpenseWithPet(
              expense: row.readTable(_db.expenses),
              pet: row.readTable(_db.pets),
            ),
          )
          .toList();
    });
  }

  Future<Expense?> getById(int id) {
    return (_db.select(_db.expenses)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> create({
    required int petId,
    required String category,
    required double amount,
    required DateTime occurredAt,
    String? note,
  }) {
    final now = DateTime.now();
    return _db.into(_db.expenses).insert(
          ExpensesCompanion.insert(
            petId: petId,
            category: category,
            amount: amount,
            occurredAt: occurredAt,
            note: Value(note),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> update({
    required int id,
    required int petId,
    required String category,
    required double amount,
    required DateTime occurredAt,
    String? note,
  }) async {
    await (_db.update(_db.expenses)..where((t) => t.id.equals(id))).write(
      ExpensesCompanion(
        petId: Value(petId),
        category: Value(category),
        amount: Value(amount),
        occurredAt: Value(occurredAt),
        note: Value(note),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.expenses)..where((t) => t.id.equals(id))).go();
  }
}
