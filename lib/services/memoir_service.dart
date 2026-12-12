import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data_models/memoir_entry.dart';
import '../data_models/user_profile.dart';
import 'database_helper.dart';
import 'memoir_notification_service.dart';
import 'preferences_service.dart';

typedef MemoirShareCallback = Future<void> Function(File file, String subject);

/// Ranked result returned by [MemoirService.fuzzySearchContacts] for `@` mentions.
class MemoirFuzzyContactMatch {
  final UserProfile profile;
  final int score;

  /// Character indices inside [UserProfile.name] matched by the fuzzy query.
  final Set<int> matchedNameIndices;

  const MemoirFuzzyContactMatch({
    required this.profile,
    required this.score,
    this.matchedNameIndices = const <int>{},
  });
}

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
  MemoirShareCallback? _shareOverrideForTesting;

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
    MemoirShareCallback? shareCallback,
  }) {
    if (dbHelper != null) _dbHelper = dbHelper;
    if (prefs != null) _prefs = prefs;
    _overrideDir = directory;
    _clockOverride = clock;
    _shareOverrideForTesting = shareCallback;
    dbFallbackQueryCountForTesting = 0;
  }

  @visibleForTesting
  void resetForTesting() {
    _dbHelper = DatabaseHelper.instance;
    _prefs = PreferencesService.instance;
    _overrideDir = null;
    _clockOverride = null;
    _shareOverrideForTesting = null;
    dbFallbackQueryCountForTesting = 0;
  }

  DateTime get now => (_clockOverride ?? DateTime.now)();

  DateTime get today => MemoirEntry.normalizeDate(now);

  String get todayKey => MemoirEntry.formatDateKey(today);

  /// Returns true when Memoir time lock is enabled and [date] is today while
  /// the current local clock is still before the configured unlock hour/minute.
  ///
  /// Past dates (retroactive fill-in) are never blocked by today's time lock.
  bool isDateTimeLocked(DateTime date) {
    if (!_prefs.memoirLockEnabled) return false;
    final currentNow = now;
    final normalized = MemoirEntry.normalizeDate(date);
    final todayDate = MemoirEntry.normalizeDate(currentNow);
    if (normalized != todayDate) return false;
    final nowMinutes = currentNow.hour * 60 + currentNow.minute;
    final unlockMinutes = _prefs.memoirLockHour * 60 + _prefs.memoirLockMinute;
    return nowMinutes < unlockMinutes;
  }

  /// Remaining duration until today's Memoir unlocks, or `null` if unlocked.
  Duration? timeUntilUnlock(DateTime date) {
    if (!isDateTimeLocked(date)) return null;
    final currentNow = now;
    final unlockAt = DateTime(
      currentNow.year,
      currentNow.month,
      currentNow.day,
      _prefs.memoirLockHour,
      _prefs.memoirLockMinute,
    );
    final diff = unlockAt.difference(currentNow);
    return diff.isNegative ? Duration.zero : diff;
  }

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
    if (isDateTimeLocked(normalized)) {
      throw StateError('Today\'s Memoir is time-locked until the unlock hour.');
    }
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

    await _writeFile(file, serializeMarkdown(entry), atomic: false);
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
    if (isDateTimeLocked(normalized)) {
      throw StateError('Today\'s Memoir is time-locked until the unlock hour.');
    }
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
    await _writeFile(file, serializeMarkdown(entry), atomic: true);
    await _dbHelper.upsertMemoirEntry(entry);
    await _prefs.recordFinalizedMemoirDate(dateKey);
    if (dateKey == todayKey) {
      try {
        await MemoirNotificationService.instance.syncSchedule();
      } catch (_) {
        // Notification sync errors must never block finalizing a Memoir.
      }
    }
    _bumpRevision();
    return entry;
  }

  /// Prepares a `.md` file for sharing, optionally omitting the day's score
  /// and/or the `## Interactions` reflections section without mutating the
  /// stored Memoir file on disk.
  Future<File> prepareShareFile(
    MemoirEntry entry, {
    bool includeScore = true,
    bool includeInteractions = true,
  }) async {
    final original = File(entry.filePath);
    final needsSanitize =
        (!includeScore && entry.score != null) ||
        (!includeInteractions && entry.interactions.isNotEmpty);
    if (!needsSanitize && await original.exists()) {
      return original;
    }

    final baseDir = _overrideDir ?? await getTemporaryDirectory();
    final shareDir = Directory(p.join(baseDir.path, '.share_exports'));
    if (!await shareDir.exists()) {
      await shareDir.create(recursive: true);
    }
    final exportFile = File(p.join(shareDir.path, '${entry.dateKey}.md'));
    final contents = serializeMarkdown(
      entry,
      includeScore: includeScore,
      includeInteractions: includeInteractions,
    );
    await exportFile.writeAsString(contents, flush: true);
    return exportFile;
  }

  /// Exports/shares [entry] as a `.md` file via the native OS share sheet,
  /// optionally hiding the score and/or people's reflections.
  Future<void> shareEntry(
    MemoirEntry entry, {
    required String subject,
    bool includeScore = true,
    bool includeInteractions = true,
  }) async {
    final file = await prepareShareFile(
      entry,
      includeScore: includeScore,
      includeInteractions: includeInteractions,
    );
    await shareEntryFile(file, subject: subject);
  }

  /// Exports/shares the entry's `.md` file via the native OS share sheet.
  Future<void> shareEntryFile(File file, {required String subject}) async {
    if (!await file.exists()) {
      throw FileSystemException('Memoir file does not exist', file.path);
    }
    if (_shareOverrideForTesting != null) {
      await _shareOverrideForTesting!(file, subject);
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'text/markdown')],
        subject: subject,
      ),
    );
  }

  /// Turkish- and accent-aware lowercase folding for contact matching.
  static String foldForMatching(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      switch (ch) {
        case 'İ':
        case 'I':
        case 'ı':
        case 'î':
        case 'Î':
        case 'ï':
        case 'Ï':
          buffer.write('i');
          break;
        case 'Ç':
        case 'ç':
          buffer.write('c');
          break;
        case 'Ğ':
        case 'ğ':
          buffer.write('g');
          break;
        case 'Ö':
        case 'ö':
          buffer.write('o');
          break;
        case 'Ş':
        case 'ş':
          buffer.write('s');
          break;
        case 'Ü':
        case 'ü':
        case 'û':
        case 'Û':
          buffer.write('u');
          break;
        case 'â':
        case 'Â':
        case 'á':
        case 'Á':
        case 'à':
        case 'À':
        case 'ä':
        case 'Ä':
          buffer.write('a');
          break;
        case 'é':
        case 'É':
        case 'è':
        case 'È':
        case 'ê':
        case 'Ê':
          buffer.write('e');
          break;
        default:
          buffer.write(ch.toLowerCase());
          break;
      }
    }
    return buffer.toString();
  }

  /// Hybrid Confidant detector merging explicit `@` mentions with fast
  /// word-boundary matching over DB profile names, nicknames, and first names.
  static List<MemoirInteraction> scanContactsInMarkdown({
    required String bodyMarkdown,
    required List<UserProfile> profiles,
    List<MemoirInteraction> explicitMentions = const <MemoirInteraction>[],
  }) {
    final result = <MemoirInteraction>[];
    final seenProfileIds = <int>{};
    final seenFoldedNames = <String>{};

    void addIfNew(MemoirInteraction item) {
      final name = item.personName.trim();
      if (name.isEmpty) return;
      final folded = foldForMatching(name);
      if (item.profileId != null) {
        if (seenProfileIds.contains(item.profileId)) return;
        seenProfileIds.add(item.profileId!);
        seenFoldedNames.add(folded);
        result.add(item.copyWith(personName: name));
      } else {
        if (seenFoldedNames.contains(folded)) return;
        seenFoldedNames.add(folded);
        result.add(item.copyWith(personName: name));
      }
    }

    // 1. Always keep explicit @-mentions first (exact profile link).
    for (final mention in explicitMentions) {
      addIfNew(mention);
    }

    // 2. Scan entry text for remaining DB contacts.
    final foldedBody = foldForMatching(bodyMarkdown);
    if (foldedBody.trim().isEmpty) return result;

    for (final profile in profiles) {
      if (profile.id != null && seenProfileIds.contains(profile.id)) continue;

      final candidates = <String>[];
      final foldedName = foldForMatching(profile.name).trim();
      if (foldedName.length >= 2) {
        candidates.add(foldedName);
      }

      final rawNickname = profile.nickname?.trim() ?? '';
      if (rawNickname.isNotEmpty) {
        final foldedNick = foldForMatching(rawNickname);
        if (foldedNick.length >= 3) {
          candidates.add(foldedNick);
        }
      }

      // First word of multi-word name (min 3 chars to prevent false positives).
      final nameWords = foldedName
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      if (nameWords.length > 1 && nameWords.first.length >= 3) {
        candidates.add(nameWords.first);
      }

      var matched = false;
      for (final term in candidates) {
        final pattern = RegExp(
          '(?<![a-z0-9])${RegExp.escape(term)}(?![a-z0-9])',
        );
        if (pattern.hasMatch(foldedBody)) {
          matched = true;
          break;
        }
      }

      if (matched) {
        addIfNew(
          MemoirInteraction(
            profileId: profile.id,
            personName: profile.name,
          ),
        );
      }
    }

    return result;
  }

  /// Fuzzy-searches [profiles] by [rawQuery] across name & nickname using
  /// Turkish-aware subsequence scoring (e.g. `am` -> `Alex Mercer`, `sm` -> `Şeyma`).
  static List<MemoirFuzzyContactMatch> fuzzySearchContacts({
    required String rawQuery,
    required List<UserProfile> profiles,
    int limit = 12,
  }) {
    final query = foldForMatching(rawQuery.trim());
    if (query.isEmpty) {
      final sorted = List<UserProfile>.from(profiles)
        ..sort((a, b) {
          if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
          return foldForMatching(a.name).compareTo(foldForMatching(b.name));
        });
      return sorted
          .take(limit)
          .map((p) => MemoirFuzzyContactMatch(profile: p, score: p.isFavorite ? 10 : 0))
          .toList();
    }

    final matches = <MemoirFuzzyContactMatch>[];
    for (final profile in profiles) {
      final nameResult = _fuzzyScoreText(query, profile.name);
      final nick = profile.nickname?.trim() ?? '';
      final nickResult =
          nick.isNotEmpty ? _fuzzyScoreText(query, nick) : null;

      if (nameResult == null && nickResult == null) continue;

      final bestScore = (() {
        final ns = nameResult?.score;
        final ks = nickResult != null ? nickResult.score - 4 : null;
        if (ns != null && ks != null) return ns >= ks ? ns : ks;
        return ns ?? ks!;
      })();

      matches.add(
        MemoirFuzzyContactMatch(
          profile: profile,
          score: bestScore + (profile.isFavorite ? 6 : 0),
          matchedNameIndices: nameResult?.indices ?? const <int>{},
        ),
      );
    }

    matches.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      if (a.profile.isFavorite != b.profile.isFavorite) {
        return a.profile.isFavorite ? -1 : 1;
      }
      return foldForMatching(a.profile.name)
          .compareTo(foldForMatching(b.profile.name));
    });

    return matches.take(limit).toList();
  }

  /// Subsequence fuzzy scorer returning null when [foldedQuery] is not a
  /// subsequence of [originalText]. Rewards prefix, word-boundary, and
  /// consecutive-character runs.
  static ({int score, Set<int> indices})? _fuzzyScoreText(
    String foldedQuery,
    String originalText,
  ) {
    final foldedTarget = foldForMatching(originalText);
    if (foldedQuery.isEmpty || foldedTarget.isEmpty) return null;

    // Fast path: prefer contiguous substring positions when present.
    final contiguousStart = foldedTarget.indexOf(foldedQuery);
    if (contiguousStart != -1) {
      final indices = <int>{
        for (var i = 0; i < foldedQuery.length; i++) contiguousStart + i,
      };
      var score = 100 + foldedQuery.length * 12;
      if (contiguousStart == 0) score += 60;
      if (foldedTarget == foldedQuery) score += 80;
      if (contiguousStart > 0 &&
          RegExp(r'[\s\-_.]').hasMatch(foldedTarget[contiguousStart - 1])) {
        score += 30;
      }
      score -= contiguousStart;
      return (score: score, indices: indices);
    }

    // Subsequence greedy match preferring word boundaries.
    final matched = <int>[];
    var targetIdx = 0;
    for (var qi = 0; qi < foldedQuery.length; qi++) {
      final qChar = foldedQuery[qi];
      var foundIdx = -1;
      var boundaryFoundIdx = -1;
      for (var ti = targetIdx; ti < foldedTarget.length; ti++) {
        if (foldedTarget[ti] == qChar) {
          if (foundIdx == -1) foundIdx = ti;
          final isBoundary = ti == 0 ||
              RegExp(r'[\s\-_.]').hasMatch(foldedTarget[ti - 1]);
          if (isBoundary) {
            boundaryFoundIdx = ti;
            break;
          }
        }
      }
      final chosen = boundaryFoundIdx != -1 ? boundaryFoundIdx : foundIdx;
      if (chosen == -1) return null;
      matched.add(chosen);
      targetIdx = chosen + 1;
    }

    var score = 40;
    for (var i = 0; i < matched.length; i++) {
      final pos = matched[i];
      if (pos == 0) score += 25;
      if (pos > 0 && RegExp(r'[\s\-_.]').hasMatch(foldedTarget[pos - 1])) {
        score += 22;
      }
      if (i > 0) {
        final gap = pos - matched[i - 1] - 1;
        if (gap == 0) {
          score += 14;
        } else {
          score -= gap.clamp(0, 10);
        }
      }
    }
    return (score: score, indices: matched.toSet());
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

  Future<void> _writeFile(
    File target,
    String contents, {
    required bool atomic,
  }) async {
    if (!atomic) {
      await target.writeAsString(contents);
      return;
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
  ///
  /// Set [includeScore] or [includeInteractions] to `false` when exporting a
  /// privacy-filtered copy for sharing.
  static String serializeMarkdown(
    MemoirEntry entry, {
    bool includeScore = true,
    bool includeInteractions = true,
  }) {
    final buffer = StringBuffer()
      ..writeln('---')
      ..writeln('date: ${entry.dateKey}');
    if (includeScore && entry.score != null) {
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

    if (includeInteractions && entry.interactions.isNotEmpty) {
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
