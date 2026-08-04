import '../../core/constants/app_constants.dart';
import '../../core/dicts/app_dicts.dart';
import '../db/app_database.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<String> get(String key, {required String fallback}) async {
    final row = await (_db.select(_db.settings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value ?? fallback;
  }

  Stream<String> watch(String key, {required String fallback}) {
    return (_db.select(_db.settings)..where((t) => t.key.equals(key)))
        .watchSingleOrNull()
        .map((row) => row?.value ?? fallback);
  }

  Future<void> set(String key, String value) async {
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now(),
          ),
        );
  }

  Stream<String> watchThemeMode() =>
      watch(AppConstants.settingThemeMode, fallback: ThemeModeDict.light);

  Future<void> setThemeMode(String mode) =>
      set(AppConstants.settingThemeMode, mode);
}
