import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../data_models/custom_field.dart';
import '../data_models/memoir_entry.dart';
import '../data_models/user_profile.dart';
import 'contact_index.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'confidants.db';
  static const int _dbVersion = 5;

  static const String tableProfiles = 'profiles';
  static const String tableCustomFields = 'custom_fields';
  static const String tableFileMappings = 'file_mappings';
  static const String tableMemoirEntries = 'memoir_entries';

  /// Incremented after every profile write so open tabs can refresh.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  void _bumpRevision() => revision.value++;

  Database? _database;
  Future<Database>? _openingDatabase;
  String? _overrideDbPathForTesting;

  /// Overrides the SQLite file path for isolated parallel test runs.
  @visibleForTesting
  Future<void> setDatabasePathForTesting(String? fullPath) async {
    await closeForTesting();
    _overrideDbPathForTesting = fullPath;
  }

  Future<Database> get database {
    if (_database != null) return Future<Database>.value(_database!);
    return _openingDatabase ??= _initDatabase().then(
      (db) {
        _database = db;
        _openingDatabase = null;
        return db;
      },
      onError: (Object error, StackTrace stackTrace) {
        _openingDatabase = null;
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
  }

  Future<Database> _initDatabase() async {
    final fullPath = _overrideDbPathForTesting ??
        p.join(await getDatabasesPath(), _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        // Enforces cascade deletion of custom_fields when a parent profile is deleted.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableProfiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_hash TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone_number TEXT NOT NULL,
        email TEXT,
        birthday TEXT,
        nickname TEXT,
        notes_to_remember TEXT NOT NULL,
        likes TEXT NOT NULL,
        dislikes TEXT NOT NULL,
        hobbies TEXT NOT NULL,
        important_dates TEXT NOT NULL DEFAULT '',
        important_events TEXT NOT NULL DEFAULT '',
        avatar_icon TEXT NOT NULL DEFAULT 'user',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        phone_normalized TEXT NOT NULL DEFAULT '',
        name_t9 TEXT NOT NULL DEFAULT '',
        is_training_enabled INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableCustomFields (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        field_key TEXT NOT NULL,
        field_value TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES $tableProfiles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableFileMappings (
        profile_hash TEXT PRIMARY KEY,
        file_path TEXT NOT NULL,
        exported_at INTEGER NOT NULL,
        checksum TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_custom_fields_profile_id ON $tableCustomFields (profile_id)',
    );
    await _createSearchIndexes(db);
    await _createMemoirTable(db);
  }

  Future<void> _createMemoirTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableMemoirEntries (
        date_key TEXT PRIMARY KEY,
        file_path TEXT NOT NULL,
        is_finalized INTEGER NOT NULL DEFAULT 0,
        score INTEGER,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createSearchIndexes(DatabaseExecutor db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_profiles_phone_normalized ON $tableProfiles (phone_normalized)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_profiles_name_t9 ON $tableProfiles (name_t9)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE $tableProfiles ADD COLUMN avatar_icon TEXT NOT NULL DEFAULT 'user'",
      );
      await db.execute(
        "ALTER TABLE $tableProfiles ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0",
      );
    }
    if (oldVersion < 3) {
      await db.execute(
        "ALTER TABLE $tableProfiles ADD COLUMN phone_normalized TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        "ALTER TABLE $tableProfiles ADD COLUMN name_t9 TEXT NOT NULL DEFAULT ''",
      );
      // Backfill the derived search columns for existing rows.
      final rows = await db.query(
        tableProfiles,
        columns: ['id', 'name', 'phone_number'],
      );
      final batch = db.batch();
      for (final row in rows) {
        batch.update(
          tableProfiles,
          {
            'phone_normalized':
                ContactIndex.normalizePhone((row['phone_number'] as String?) ?? ''),
            'name_t9': ContactIndex.toT9((row['name'] as String?) ?? ''),
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
      await batch.commit(noResult: true);
      await _createSearchIndexes(db);
    }
    if (oldVersion < 4) {
      await db.execute(
        "ALTER TABLE $tableProfiles ADD COLUMN important_dates TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        "ALTER TABLE $tableProfiles ADD COLUMN important_events TEXT NOT NULL DEFAULT ''",
      );
    }
    if (oldVersion < 5) {
      await _createMemoirTable(db);
    }
  }

  Future<int> saveProfile(UserProfile profile) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final updatedProfile = profile.copyWith(updatedAt: now);

    final savedId = await db.transaction((txn) async {
      int profileId;
      if (updatedProfile.id != null) {
        profileId = updatedProfile.id!;
        await txn.update(
          tableProfiles,
          updatedProfile.toMap(),
          where: 'id = ?',
          whereArgs: [profileId],
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else {
        final existing = await txn.query(
          tableProfiles,
          columns: ['id', 'created_at'],
          where: 'profile_hash = ?',
          whereArgs: [updatedProfile.profileHash],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          profileId = existing.first['id'] as int;
          final originalCreatedAt = existing.first['created_at'] as int;
          final mergedMap = updatedProfile
              .copyWith(id: profileId, createdAt: originalCreatedAt)
              .toMap();
          await txn.update(
            tableProfiles,
            mergedMap,
            where: 'id = ?',
            whereArgs: [profileId],
          );
        } else {
          profileId = await txn.insert(
            tableProfiles,
            updatedProfile.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await txn.delete(
        tableCustomFields,
        where: 'profile_id = ?',
        whereArgs: [profileId],
      );

      for (final field in updatedProfile.customFields) {
        if (field.fieldKey.trim().isEmpty) continue;
        await txn.insert(
          tableCustomFields,
          field.toMap(overrideProfileId: profileId),
        );
      }

      return profileId;
    });
    _bumpRevision();
    return savedId;
  }

  Future<void> toggleFavorite(int id, bool isFavorite) async {
    final db = await database;
    await db.update(
      tableProfiles,
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    _bumpRevision();
  }

  /// Exact lookup by normalized phone digits, served by `idx_profiles_phone_normalized`.
  Future<UserProfile?> findProfileByPhone(String rawPhone) async {
    final normalized = ContactIndex.normalizePhone(rawPhone);
    if (normalized.isEmpty) return null;
    final db = await database;
    final rows = await db.query(
      tableProfiles,
      where: 'phone_normalized = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final hydrated = await _hydrateProfilesWithCustomFields(db, rows);
    return hydrated.first;
  }

  /// Live dialer matching: phone digits anywhere in the number, or T9 name
  /// digits at the start of any word in the name. Prefix/exact hits rank first.
  Future<List<UserProfile>> searchForDialer(String dialInput, {int limit = 30}) async {
    final digits = ContactIndex.normalizePhone(dialInput);
    if (digits.isEmpty) return const [];

    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT * FROM $tableProfiles
      WHERE phone_normalized LIKE ?
         OR name_t9 LIKE ?
         OR name_t9 LIKE ?
      ORDER BY
        CASE
          WHEN phone_normalized = ? THEN 0
          WHEN phone_normalized LIKE ? THEN 1
          WHEN name_t9 LIKE ? THEN 2
          ELSE 3
        END,
        is_favorite DESC,
        name COLLATE NOCASE ASC
      LIMIT ?
      ''',
      [
        '%$digits%',
        '$digits%',
        '% $digits%',
        digits,
        '$digits%',
        '$digits%',
        limit,
      ],
    );
    return _hydrateProfilesWithCustomFields(db, rows);
  }

  Future<List<UserProfile>> getAllProfiles({String? searchQuery}) async {
    final db = await database;
    final trimmed = searchQuery?.trim() ?? '';

    final List<Map<String, dynamic>> profileRows;
    if (trimmed.isEmpty) {
      profileRows = await db.query(
        tableProfiles,
        orderBy: 'is_favorite DESC, name COLLATE NOCASE ASC',
      );
    } else {
      final pattern = '%$trimmed%';
      profileRows = await db.query(
        tableProfiles,
        where:
            'name LIKE ? OR phone_number LIKE ? OR nickname LIKE ? OR notes_to_remember LIKE ?',
        whereArgs: [pattern, pattern, pattern, pattern],
        orderBy: 'is_favorite DESC, name COLLATE NOCASE ASC',
      );
    }

    return _hydrateProfilesWithCustomFields(db, profileRows);
  }

  Future<List<UserProfile>> getTrainingEnabledProfiles() async {
    final db = await database;
    final profileRows = await db.query(
      tableProfiles,
      where: 'is_training_enabled = ?',
      whereArgs: [1],
      orderBy: 'is_favorite DESC, name COLLATE NOCASE ASC',
    );
    return _hydrateProfilesWithCustomFields(db, profileRows);
  }

  Future<UserProfile?> getProfileById(int id) async {
    final db = await database;
    final rows = await db.query(
      tableProfiles,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final hydrated = await _hydrateProfilesWithCustomFields(db, rows);
    return hydrated.first;
  }

  Future<UserProfile?> getProfileByHash(String profileHash) async {
    final db = await database;
    final rows = await db.query(
      tableProfiles,
      where: 'profile_hash = ?',
      whereArgs: [profileHash],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final hydrated = await _hydrateProfilesWithCustomFields(db, rows);
    return hydrated.first;
  }

  Future<int> deleteProfile(int id) async {
    final db = await database;
    final deleted = await db.transaction((txn) async {
      final rows = await txn.query(
        tableProfiles,
        columns: ['profile_hash'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (rows.isNotEmpty) {
        final hash = rows.first['profile_hash'] as String;
        await txn.delete(
          tableFileMappings,
          where: 'profile_hash = ?',
          whereArgs: [hash],
        );
      }

      return txn.delete(
        tableProfiles,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    _bumpRevision();
    return deleted;
  }

  Future<void> upsertFileMapping({
    required String profileHash,
    required String filePath,
    required int exportedAt,
    required String checksum,
  }) async {
    final db = await database;
    await db.insert(
      tableFileMappings,
      {
        'profile_hash': profileHash,
        'file_path': filePath,
        'exported_at': exportedAt,
        'checksum': checksum,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getFileMapping(String profileHash) async {
    final db = await database;
    final rows = await db.query(
      tableFileMappings,
      where: 'profile_hash = ?',
      whereArgs: [profileHash],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, dynamic>>> getAllFileMappings() async {
    final db = await database;
    return db.query(
      tableFileMappings,
      orderBy: 'exported_at DESC',
    );
  }

  Future<void> deleteFileMapping(String profileHash) async {
    final db = await database;
    await db.delete(
      tableFileMappings,
      where: 'profile_hash = ?',
      whereArgs: [profileHash],
    );
  }

  Future<void> upsertMemoirEntry(MemoirEntry entry) async {
    final db = await database;
    await db.insert(
      tableMemoirEntries,
      entry.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MemoirEntry?> getMemoirEntryRecord(String dateKey) async {
    final db = await database;
    final rows = await db.query(
      tableMemoirEntries,
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MemoirEntry.fromDbMap(rows.first);
  }

  /// Fetches all Memoir index rows for [year]/[month] using a primary-key range scan.
  Future<Map<String, MemoirEntry>> getMemoirEntriesForMonth(
    int year,
    int month,
  ) async {
    final db = await database;
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final startKey = '$y-$m-01';
    final endKey = '$y-$m-31';

    final rows = await db.query(
      tableMemoirEntries,
      where: 'date_key >= ? AND date_key <= ?',
      whereArgs: [startKey, endKey],
      orderBy: 'date_key ASC',
    );

    final result = <String, MemoirEntry>{};
    for (final row in rows) {
      final entry = MemoirEntry.fromDbMap(row);
      result[entry.dateKey] = entry;
    }
    return result;
  }

  Future<List<MemoirEntry>> getAllMemoirEntryRecords({
    bool finalizedOnly = false,
  }) async {
    final db = await database;
    final rows = await db.query(
      tableMemoirEntries,
      where: finalizedOnly ? 'is_finalized = 1' : null,
      orderBy: 'date_key DESC',
    );
    return rows.map(MemoirEntry.fromDbMap).toList();
  }

  Future<void> deleteMemoirEntryRecord(String dateKey) async {
    final db = await database;
    await db.delete(
      tableMemoirEntries,
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
  }

  /// Closes the cached database handle for clean test isolation.
  @visibleForTesting
  Future<void> closeForTesting() async {
    if (_openingDatabase != null) {
      try {
        await _openingDatabase;
      } catch (_) {}
      _openingDatabase = null;
    }
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  Future<List<UserProfile>> _hydrateProfilesWithCustomFields(
    DatabaseExecutor db,
    List<Map<String, dynamic>> profileRows,
  ) async {
    if (profileRows.isEmpty) return const [];

    final allCustomRows = await db.query(tableCustomFields);
    final groupedFields = <int, List<CustomField>>{};

    for (final row in allCustomRows) {
      final field = CustomField.fromMap(row);
      final pId = field.profileId;
      if (pId != null) {
        groupedFields.putIfAbsent(pId, () => []).add(field);
      }
    }

    return profileRows.map((row) {
      final id = row['id'] as int?;
      final fields = id != null ? (groupedFields[id] ?? const []) : const <CustomField>[];
      return UserProfile.fromMap(row, customFields: fields);
    }).toList();
  }
}
