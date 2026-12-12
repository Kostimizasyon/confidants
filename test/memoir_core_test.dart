import 'dart:io';
import 'package:confidants/data_models/memoir_entry.dart';
import 'package:confidants/frontend/theme/app_colors.dart';
import 'package:confidants/services/database_helper.dart';
import 'package:confidants/services/memoir_service.dart';
import 'package:confidants/services/preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PreferencesService.instance.init();
    tempDir = await Directory.systemTemp.createTemp('confidants_memoir_test_');
    await DatabaseHelper.instance.setDatabasePathForTesting(
      inMemoryDatabasePath,
    );
    MemoirService.instance.configureForTesting(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 12, 21, 30),
    );
  });

  tearDown(() async {
    MemoirService.instance.resetForTesting();
    await DatabaseHelper.instance.setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('AppColors Memoir score palette', () {
    test('maps /100 scores to exact user-selected hex tiers', () {
      expect(AppColors.memoirScoreColor(0), AppColors.memoirDarkRed);
      expect(AppColors.memoirScoreColor(29), AppColors.memoirDarkRed);
      expect(AppColors.memoirScoreColor(30), AppColors.memoirRed);
      expect(AppColors.memoirScoreColor(49), AppColors.memoirRed);
      expect(AppColors.memoirScoreColor(50), AppColors.memoirOrange);
      expect(AppColors.memoirScoreColor(69), AppColors.memoirOrange);
      expect(AppColors.memoirScoreColor(70), AppColors.memoirYellow);
      expect(AppColors.memoirScoreColor(79), AppColors.memoirYellow);
      expect(AppColors.memoirScoreColor(80), AppColors.memoirGreen);
      expect(AppColors.memoirScoreColor(89), AppColors.memoirGreen);
      expect(AppColors.memoirScoreColor(90), AppColors.memoirGold);
      expect(AppColors.memoirScoreColor(100), AppColors.memoirGold);
    });
  });

  group('MemoirService Markdown codec', () {
    test('round-trips frontmatter, body, and parsed interactions cleanly', () {
      final entry = MemoirEntry(
        dateKey: '2026-12-12',
        filePath: '/tmp/2026-12-12.md',
        isFinalized: true,
        score: 94,
        bodyMarkdown: '# Great Day\n\nHad **espresso** with @Alex and sketched out plans.',
        interactions: const [
          MemoirInteraction(
            profileId: 7,
            personName: 'Alex',
            note: 'Sharp feedback on launch: very focused.',
          ),
          MemoirInteraction(
            personName: 'Maya',
            note: 'Quick catch-up near campus.',
          ),
          MemoirInteraction(personName: 'Deniz'),
        ],
        createdAt: 1000,
        updatedAt: 2000,
      );

      final md = MemoirService.serializeMarkdown(entry);
      final parsed = MemoirService.parseMarkdown(md);

      expect(parsed.dateKey, '2026-12-12');
      expect(parsed.score, 94);
      expect(parsed.isFinalized, isTrue);
      expect(parsed.bodyMarkdown, entry.bodyMarkdown);
      expect(parsed.interactions, entry.interactions);
    });
  });

  group('MemoirService storage & SharedPreferences-first finalization check', () {
    test(
      'uses SharedPreferences fast path with 0 SQLite fallback queries, falls back to SQLite on miss, and backfills prefs',
      () async {
        final service = MemoirService.instance;
        final today = DateTime(2026, 12, 12);

        // Initially not finalized.
        expect(service.isTodayFinalizedFast(), isFalse);
        expect(await service.isTodayFinalized(), isFalse);
        expect(service.dbFallbackQueryCountForTesting, 1);

        // Finalize today.
        final finalized = await service.finalizeEntry(
          date: today,
          bodyMarkdown: 'Productive evening working on **Memoir**.',
          score: 88,
          interactions: const [
            MemoirInteraction(profileId: 3, personName: 'Kerem', note: 'Great chat'),
          ],
        );

        expect(finalized.isFinalized, isTrue);
        expect(finalized.score, 88);
        expect(await File(finalized.filePath).exists(), isTrue);
        expect(PreferencesService.instance.lastFinalizedMemoirDate, '2026-12-12');

        // Fast path hits SharedPreferences only (no new DB fallback query).
        service.dbFallbackQueryCountForTesting = 0;
        expect(service.isTodayFinalizedFast(), isTrue);
        expect(await service.isTodayFinalized(), isTrue);
        expect(service.dbFallbackQueryCountForTesting, 0);

        // Simulate cleared SharedPreferences -> falls back to SQLite and backfills.
        await PreferencesService.instance.setLastFinalizedMemoirDate(null);
        expect(service.isTodayFinalizedFast(), isFalse);
        expect(await service.isTodayFinalized(), isTrue);
        expect(service.dbFallbackQueryCountForTesting, 1);
        expect(PreferencesService.instance.lastFinalizedMemoirDate, '2026-12-12');

        // Next check returns to 0 ms fast path.
        expect(await service.isTodayFinalized(), isTrue);
        expect(service.dbFallbackQueryCountForTesting, 1);

        // Retroactively finalizing an older day does not overwrite today's flag.
        await service.finalizeEntry(
          date: DateTime(2026, 12, 3),
          bodyMarkdown: 'Retroactive entry',
          score: 72,
        );
        expect(PreferencesService.instance.lastFinalizedMemoirDate, '2026-12-12');

        // Reloading from disk & DB preserves body and interactions.
        final reloaded = await service.loadEntry(today);
        expect(reloaded.isFinalized, isTrue);
        expect(reloaded.score, 88);
        expect(reloaded.bodyMarkdown, 'Productive evening working on **Memoir**.');
        expect(reloaded.interactions.length, 1);
        expect(reloaded.interactions.first.personName, 'Kerem');
        expect(reloaded.interactions.first.profileId, 3);
      },
    );

    test('enforces permanent lock, 01.12.2026 floor, future guard, and 0..100 range', () async {
      final service = MemoirService.instance;
      final dec5 = DateTime(2026, 12, 5);

      await service.saveDraft(date: dec5, bodyMarkdown: 'Draft text');
      await service.finalizeEntry(
        date: dec5,
        bodyMarkdown: 'Final text',
        score: 65,
      );

      // Finalized day is permanently locked.
      expect(
        () => service.saveDraft(date: dec5, bodyMarkdown: 'Mutated'),
        throwsStateError,
      );
      expect(
        () => service.finalizeEntry(
          date: dec5,
          bodyMarkdown: 'Again',
          score: 99,
        ),
        throwsStateError,
      );

      // Date floor (01.12.2026) and future guard.
      expect(
        () => service.saveDraft(
          date: DateTime(2026, 11, 30),
          bodyMarkdown: 'Too early',
        ),
        throwsArgumentError,
      );
      expect(
        () => service.saveDraft(
          date: DateTime(2026, 12, 13),
          bodyMarkdown: 'Tomorrow',
        ),
        throwsArgumentError,
      );

      // Score must be within 0..100.
      expect(
        () => service.finalizeEntry(
          date: DateTime(2026, 12, 6),
          bodyMarkdown: 'Invalid score',
          score: 101,
        ),
        throwsRangeError,
      );

      // Month query returns indexed December entries.
      final monthMap = await service.getMonthSummaries(2026, 12);
      expect(monthMap.keys, contains('2026-12-05'));
      expect(monthMap['2026-12-05']?.score, 65);
    });

    test('default 9 PM time lock blocks today before 21:00 but allows past dates and unlocks at 21:00', () async {
      final service = MemoirService.instance;
      expect(PreferencesService.instance.memoirLockEnabled, isTrue);
      expect(PreferencesService.instance.memoirLockHour, 21);
      expect(PreferencesService.instance.memoirLockMinute, 0);

      // At 18:00: today is locked, yesterday is unlocked.
      service.configureForTesting(
        directory: tempDir,
        clock: () => DateTime(2026, 12, 12, 18, 0),
      );
      expect(service.isDateTimeLocked(DateTime(2026, 12, 12)), isTrue);
      expect(service.isDateTimeLocked(DateTime(2026, 12, 11)), isFalse);
      expect(service.timeUntilUnlock(DateTime(2026, 12, 12)), const Duration(hours: 3));
      expect(
        () => service.saveDraft(date: DateTime(2026, 12, 12), bodyMarkdown: 'Too early'),
        throwsStateError,
      );

      // Past day still works retroactively.
      await service.saveDraft(date: DateTime(2026, 12, 11), bodyMarkdown: 'Past draft');

      // Setting unlock hour to 18:00 unlocks immediately.
      await PreferencesService.instance.setMemoirLock(enabled: true, hour: 18, minute: 0);
      expect(service.isDateTimeLocked(DateTime(2026, 12, 12)), isFalse);
      await service.saveDraft(date: DateTime(2026, 12, 12), bodyMarkdown: 'Now open');
    });
  });
}
