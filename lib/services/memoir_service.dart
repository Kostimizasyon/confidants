import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data_models/memoir_entry.dart';
import 'database_helper.dart';
import 'preferences_service.dart';

/// Parsed representation of a Memoir `.md` file on disk.
class ParsedMemoirMarkdown {
  final String? dateKey;
  final int? score;
  final bool isFinalized;
  final String bodyMarkdown;
  final List<MemoirInteraction> interactions;

  const ParsedMemoirMarkdown({
    this.dateKey,
    this.score,
    this.isFinalized = false,
    this.bodyMarkdown = '',
    this.interactions = const <MemoirInteraction>[],
  });
}

/// Manages Memoir `.md` files, SQLite index records, and the fast
/// `SharedPreferences`-first finalization check.
class MemoirService {
  MemoirService._();

  static final MemoirService instance = MemoirService._();

  static const String _entriesFolderName = 'memoir_entries';
  static const String _interactionsHeader = '## Interactions';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  DatabaseHelper _dbHelper = DatabaseHelper.instance;
  PreferencesService _prefs = PreferencesService.instance;
  Directory? _overrideDir;
  DateTime Function()? _clockOverride;

  /// Test counter verifying that fast-path checks avoid querying SQLite.
  @visibleForTesting
  int dbFallbackQueryCountForTesting = 0;

  void _bumpRevision() => revision.value++;

  @visibleForTesting
  void configureForTesting({
    DatabaseHelper? dbHelper,
    PreferencesService? prefs,
    Directory? directory,
    DateTime Function()? clock,
  }) {
    if (dbHelper != null) _dbHelper = dbHelper;
    if (prefs != null) _prefs = prefs;
    _overrideDir = directory;
    _clockOverride = clock;
    dbFallbackQueryCountForTesting = 0;
  }

  @visibleForTesting
  void resetForTesting() {
    _dbHelper = DatabaseHelper.instance;
    _prefs = PreferencesService.instance;
    _overrideDir = null;
    _clockOverride = null;
    dbFallbackQueryCountForTesting = 0;
  }

  DateTime get now => (_clockOverride ?? DateTime.now)();

  DateTime get today => MemoirEntry.normalizeDate(now);

  String get todayKey => MemoirEntry.formatDateKey(today);

  /// Synchronous 0 ms check against `SharedPreferences` (zero SQLite query).
  bool isTodayFinalizedFast() => _prefs.isMemoirFinalizedForDateFast(todayKey);

  /// Checks `SharedPreferences` first; falls back to SQLite ONLY on miss or error.
  ///
  /// When the SQLite fallback confirms today is finalized, it backfills
  /// `SharedPreferences` so subsequent checks stay on the 0 ms fast path.
  Future<bool> isTodayFinalized() async {
    final key = todayKey;
    try {
      if (_prefs.isMemoirFinalizedForDateFast(key)) {
        return true;
      }
    } catch (_) {
      // Fall through to SQLite fallback below.
    }

    dbFallbackQueryCountForTesting++;
    final record = await _dbHelper.getMemoirEntryRecord(key);
    if (record != null && record.isFinalized) {
      await _prefs.recordFinalizedMemoirDate(key);
      return true;
    }
    return false;
  }

  Future<Directory> getMemoirDirectory() async {
    if (_overrideDir != null) {
      if (!await _overrideDir!.exists()) {
        await _overrideDir!.create(recursive: true);
      }
      return _overrideDir!;
    }
    final appDocs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDocs.path, _entriesFolderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> getEntryFile(String dateKey) async {
    final dir = await getMemoirDirectory();
    return File(p.join(dir.path, '$dateKey.md'));
  }

  /// Loads a single day's [MemoirEntry] by combining its SQLite index record
  /// with the full Markdown body & parsed interactions from disk.
  Future<MemoirEntry> loadEntry(DateTime date) async {
    final normalized = MemoirEntry.normalizeDate(date);
    final dateKey = MemoirEntry.formatDateKey(normalized);
    final record = await _dbHelper.getMemoirEntryRecord(dateKey);
    final defaultFile = await getEntryFile(dateKey);
    final file = record != null ? File(record.filePath) : defaultFile;

    ParsedMemoirMarkdown? parsed;
    if (await file.exists()) {
      final raw = await file.readAsString();
      parsed = parseMarkdown(raw);
    }

    if (record == null && parsed == null) {
      return MemoirEntry.draft(
        dateKey: dateKey,
        filePath: defaultFile.path,
      );
    }

    final nowMs = now.millisecondsSinceEpoch;
    final isFinalized = (record?.isFinalized ?? false) ||
        (parsed?.isFinalized ?? false);
    final score = record?.score ?? parsed?.score;

    final entry = MemoirEntry(
      dateKey: dateKey,
      filePath: file.path,
      isFinalized: isFinalized,
      score: score,
      bodyMarkdown: parsed?.bodyMarkdown ?? '',
      interactions: parsed?.interactions ?? const <MemoirInteraction>[],
      createdAt: record?.createdAt ?? nowMs,
      updatedAt: record?.updatedAt ?? nowMs,
    );

    // Reconcile DB if a finalized .md file exists on disk without an index row.
    if (record == null && parsed != null) {
      await _dbHelper.upsertMemoirEntry(entry);
      if (isFinalized) {
        await _prefs.recordFinalizedMemoirDate(dateKey);
      }
    }

    return entry;
  }

  /// Fetches lightweight month index records from SQLite (no `.md` disk reads).
  Future<Map<String, MemoirEntry>> getMonthSummaries(
    int year,
    int month,
  ) {
    return _dbHelper.getMemoirEntriesForMonth(year, month);
  }

  /// Saves an unlocked draft to `.md` and updates the SQLite index.
  Future<MemoirEntry> saveDraft({
    required DateTime date,
    required String bodyMarkdown,
    List<MemoirInteraction> interactions = const <MemoirInteraction>[],
  }) async {
    final normalized = MemoirEntry.normalizeDate(date);
    _assertSelectableDate(normalized);
    final dateKey = MemoirEntry.formatDateKey(normalized);

    final existing = await _dbHelper.getMemoirEntryRecord(dateKey);
    if (existing != null && existing.isFinalized) {
      throw StateError('Memoir entry for $dateKey is finalized and locked.');
    }

    final file = existing != null
        ? File(existing.filePath)
        : await getEntryFile(dateKey);
    final nowMs = now.millisecondsSinceEpoch;

    final entry = MemoirEntry(
      dateKey: dateKey,
      filePath: file.path,
      isFinalized: false,
      score: null,
      bodyMarkdown: bodyMarkdown,
      interactions: interactions,
      createdAt: existing?.createdAt ?? nowMs,
      updatedAt: nowMs,
    );

    await _writeFileAtomically(file, serializeMarkdown(entry));
    await _dbHelper.upsertMemoirEntry(entry);
    _bumpRevision();
    return entry;
  }

  /// Permanently locks a Memoir day with its `/100` [score] and optional [interactions].
  Future<MemoirEntry> finalizeEntry({
    required DateTime date,
    required String bodyMarkdown,
    required int score,
    List<MemoirInteraction> interactions = const <MemoirInteraction>[],
  }) async {
    final normalized = MemoirEntry.normalizeDate(date);
    _assertSelectableDate(normalized);
    if (score < 0 || score > 100) {
      throw RangeError.range(score, 0, 100, 'score');
    }

    final dateKey = MemoirEntry.formatDateKey(normalized);
    final existing = await _dbHelper.getMemoirEntryRecord(dateKey);
    if (existing != null && existing.isFinalized) {
      throw StateError('Memoir entry for $dateKey is already finalized.');
    }

    final file = existing != null
        ? File(existing.filePath)
        : await getEntryFile(dateKey);
    final nowMs = now.millisecondsSinceEpoch;

    final cleanedInteractions = interactions
        .where((i) => i.personName.trim().isNotEmpty)
        .map(
          (i) => i.copyWith(
            personName: i.personName.trim(),
            note: i.note.trim(),
          ),
        )
        .toList();

    final entry = MemoirEntry(
      dateKey: dateKey,
      filePath: file.path,
      isFinalized: true,
      score: score,
      bodyMarkdown: bodyMarkdown,
      interactions: cleanedInteractions,
      createdAt: existing?.createdAt ?? nowMs,
      updatedAt: nowMs,
    );

    // Write .md first, then index in SQLite, then advance SharedPreferences fast flag.
    await _writeFileAtomically(file, serializeMarkdown(entry));
    await _dbHelper.upsertMemoirEntry(entry);
    await _prefs.recordFinalizedMemoirDate(dateKey);
    _bumpRevision();
    return entry;
  }

  void _assertSelectableDate(DateTime normalizedDate) {
    if (normalizedDate.isBefore(MemoirEntry.minDate)) {
      throw ArgumentError(
        'Memoir dates cannot precede ${MemoirEntry.formatDateKey(MemoirEntry.minDate)}.',
      );
    }
    if (normalizedDate.isAfter(today)) {
      throw ArgumentError('Memoir entries cannot be written for future dates.');
    }
  }

  Future<void> _writeFileAtomically(File target, String contents) async {
    if (!await target.parent.exists()) {
      await target.parent.create(recursive: true);
    }
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(contents, flush: true);
    try {
      await tmp.rename(target.path);
    } catch (_) {
      await target.writeAsString(contents, flush: true);
      if (await tmp.exists()) {
        await tmp.delete();
      }
    }
  }

  /// Serializes [entry] into clean Markdown with YAML frontmatter and an
  /// optional `## Interactions` section so every detail travels in one `.md` file.
  static String serializeMarkdown(MemoirEntry entry) {
    final buffer = StringBuffer()
      ..writeln('---')
      ..writeln('date: ${entry.dateKey}');
    if (entry.score != null) {
      buffer.writeln('score: ${entry.score}');
    }
    buffer
      ..writeln('finalized: ${entry.isFinalized}')
      ..writeln('---');

    final trimmedBody = entry.bodyMarkdown.trimRight();
    if (trimmedBody.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln(trimmedBody);
    }

    if (entry.interactions.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln(_interactionsHeader);
      for (final item in entry.interactions) {
        final safeName = item.personName.replaceAll('\n', ' ').trim();
        if (safeName.isEmpty) continue;
        final safeNote =
            item.note.replaceAll(RegExp(r'\r?\n+'), ' ').trim();
        final idTag =
            item.profileId != null ? ' `[profile_id: ${item.profileId}]`' : '';
        if (safeNote.isNotEmpty) {
          buffer.writeln('- **$safeName**$idTag: $safeNote');
        } else {
          buffer.writeln('- **$safeName**$idTag');
        }
      }
    }

    return buffer.toString();
  }

  static final RegExp _interactionLineRegex = RegExp(
    r'^-\s+\*\*(.+?)\*\*(?:\s+`\[profile_id:\s*(\d+)\]`)?(?::\s*(.*))?$',
  );

  /// Parses a Memoir `.md` file back into frontmatter metadata, Markdown body,
  /// and structured [MemoirInteraction] entries.
  static ParsedMemoirMarkdown parseMarkdown(String raw) {
    final normalized = raw.replaceAll('\r\n', '\n');
    String? dateKey;
    int? score;
    bool isFinalized = false;
    String remainder = normalized;

    if (normalized.startsWith('---\n')) {
      final closingIndex = normalized.indexOf('\n---\n', 4);
      final closingAtEnd =
          closingIndex == -1 && normalized.endsWith('\n---')
              ? normalized.length - 4
              : closingIndex;
      if (closingAtEnd != -1) {
        final frontmatter = normalized.substring(4, closingAtEnd);
        for (final line in frontmatter.split('\n')) {
          final sep = line.indexOf(':');
          if (sep == -1) continue;
          final key = line.substring(0, sep).trim().toLowerCase();
          final value = line.substring(sep + 1).trim();
          switch (key) {
            case 'date':
              dateKey = value;
              break;
            case 'score':
              score = int.tryParse(value);
              break;
            case 'finalized':
              isFinalized = value.toLowerCase() == 'true';
              break;
          }
        }
        final bodyStart =
            closingIndex != -1 ? closingIndex + 5 : normalized.length;
        remainder =
            bodyStart < normalized.length ? normalized.substring(bodyStart) : '';
      }
    }

    final interactions = <MemoirInteraction>[];
    String bodyPart = remainder;

    final headerPattern = RegExp(r'(^|\n)## Interactions\s*(\n|$)');
    final matches = headerPattern.allMatches(remainder).toList();
    if (matches.isNotEmpty) {
      final lastMatch = matches.last;
      bodyPart = remainder.substring(0, lastMatch.start);
      final interactionsBlock = remainder.substring(lastMatch.end);
      for (final rawLine in interactionsBlock.split('\n')) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;
        final m = _interactionLineRegex.firstMatch(line);
        if (m == null) continue;
        final name = m.group(1)?.trim() ?? '';
        if (name.isEmpty) continue;
        final idRaw = m.group(2);
        final note = m.group(3)?.trim() ?? '';
        interactions.add(
          MemoirInteraction(
            profileId: idRaw != null ? int.tryParse(idRaw) : null,
            personName: name,
            note: note,
          ),
        );
      }
    }

    return ParsedMemoirMarkdown(
      dateKey: dateKey,
      score: score,
      isFinalized: isFinalized,
      bodyMarkdown: bodyPart.trim(),
      interactions: interactions,
    );
  }
}
