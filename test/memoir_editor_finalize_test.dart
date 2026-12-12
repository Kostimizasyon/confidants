import 'dart:async';
import 'dart:io';
import 'package:confidants/data_models/memoir_entry.dart';
import 'package:confidants/data_models/user_profile.dart';
import 'package:confidants/frontend/memoir_page/memoir_page.dart';
import 'package:confidants/frontend/util/proteinbar.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:confidants/services/database_helper.dart';
import 'package:confidants/services/memoir_service.dart';
import 'package:confidants/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget _buildMemoirApp() {
  return const MaterialApp(
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: MemoirPage(),
  );
}

Future<void> _settleWithIo(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
  await tester.pumpAndSettle();
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() predicate, {
  int maxCycles = 40,
}) async {
  for (var i = 0; i < maxCycles && !predicate(); i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PreferencesService.instance.init();
    tempDir = await Directory.systemTemp.createTemp('confidants_memoir_c34_');
    await DatabaseHelper.instance.setDatabasePathForTesting(
      inMemoryDatabasePath,
    );
    MemoirService.instance.configureForTesting(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 12, 21, 0),
    );
  });

  tearDown(() async {
    ProteinBar.dismiss();
    MemoirService.instance.resetForTesting();
    await DatabaseHelper.instance.setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Hybrid contact scanner', () {
    test('merges explicit @mentions with Turkish-folded names, nicknames, and first names', () {
      final profiles = [
        const UserProfile(
          id: 1,
          profileHash: 'h1',
          name: 'Alex Mercer',
          phoneNumber: '+1 555 0001',
          createdAt: 0,
          updatedAt: 0,
        ),
        const UserProfile(
          id: 2,
          profileHash: 'h2',
          name: 'Şeyma Kaya',
          nickname: 'Seym',
          phoneNumber: '+90 555 0002',
          createdAt: 0,
          updatedAt: 0,
        ),
        const UserProfile(
          id: 3,
          profileHash: 'h3',
          name: 'Al',
          phoneNumber: '+1 555 0003',
          createdAt: 0,
          updatedAt: 0,
        ),
      ];

      final detected = MemoirService.scanContactsInMarkdown(
        bodyMarkdown: 'Grabbed tea with @Alex Mercer and also met seym at noon.',
        profiles: profiles,
        explicitMentions: const [
          MemoirInteraction(profileId: 1, personName: 'Alex Mercer'),
        ],
      );

      // Deduplicated Alex + nickname-matched Şeyma; "also" must NOT match "Al".
      expect(detected.map((i) => i.personName).toList(), [
        'Alex Mercer',
        'Şeyma Kaya',
      ]);
      expect(detected.map((i) => i.profileId).toList(), [1, 2]);
    });

    test('fuzzySearchContacts matches initials, subsequences, Turkish chars, and ranks best matches first', () {
      final profiles = [
        const UserProfile(
          id: 1,
          profileHash: 'h1',
          name: 'Alex Mercer',
          nickname: 'Al',
          phoneNumber: '+1 555 0001',
          isFavorite: true,
          createdAt: 0,
          updatedAt: 0,
        ),
        const UserProfile(
          id: 2,
          profileHash: 'h2',
          name: 'Şeyma Kaya',
          nickname: 'Seym',
          phoneNumber: '+90 555 0002',
          createdAt: 0,
          updatedAt: 0,
        ),
        const UserProfile(
          id: 3,
          profileHash: 'h3',
          name: 'Deniz Arslan',
          phoneNumber: '+90 555 0003',
          createdAt: 0,
          updatedAt: 0,
        ),
      ];

      // Subsequence initials: "am" -> "Alex Mercer" (indices 0 and 5).
      final amMatches = MemoirService.fuzzySearchContacts(
        rawQuery: 'am',
        profiles: profiles,
      );
      expect(amMatches.length, 1);
      expect(amMatches.first.profile.name, 'Alex Mercer');
      expect(amMatches.first.matchedNameIndices, {0, 5});

      // Turkish-folded subsequence: "sk" -> "Şeyma Kaya".
      final skMatches = MemoirService.fuzzySearchContacts(
        rawQuery: 'sk',
        profiles: profiles,
      );
      expect(skMatches.length, 1);
      expect(skMatches.first.profile.name, 'Şeyma Kaya');

      // Empty query returns favorites first.
      final all = MemoirService.fuzzySearchContacts(
        rawQuery: '',
        profiles: profiles,
      );
      expect(all.first.profile.name, 'Alex Mercer');
      expect(all.length, 3);
    });
  });

  group('Chunk 3: Markdown editor, toolbar, preview & share', () {
    testWidgets(
      'formatting toolbar inserts Markdown, Preview renders it, and Share exports the .md file',
      (WidgetTester tester) async {
        final shareCompleter = Completer<({File file, String subject})>();
        MemoirService.instance.configureForTesting(
          directory: tempDir,
          clock: () => DateTime(2026, 12, 12, 21, 0),
          shareCallback: (file, subject) async {
            if (!shareCompleter.isCompleted) {
              shareCompleter.complete((file: file, subject: subject));
            }
          },
        );

        await tester.pumpWidget(_buildMemoirApp());
        await _settleWithIo(tester);

        final inputFinder = find.byKey(const ValueKey('memoir_markdown_input'));
        await tester.tap(inputFinder);
        await tester.enterText(inputFinder, 'Hello world');
        await tester.pump();

        // Select "Hello" and apply Bold.
        final tf = tester.widget<TextField>(inputFinder);
        tf.controller!.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
        await tester.tap(find.byKey(const ValueKey('memoir_fmt_bold')));
        await tester.pump();
        expect(tf.controller!.text, '**Hello** world');

        // Apply Heading prefix to the line.
        await tester.tap(find.byKey(const ValueKey('memoir_fmt_heading')));
        await tester.pump();
        expect(tf.controller!.text, '# **Hello** world');

        // Switch to Preview mode and verify rendered text appears without raw markers.
        await tester.tap(find.byKey(const ValueKey('memoir_mode_preview')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('memoir_markdown_input')), findsNothing);
        expect(find.byKey(const ValueKey('memoir_preview_scroll')), findsOneWidget);

        // Tap Share button -> opens Share Memoir sheet; confirm exports .md file.
        await tester.tap(find.byKey(const ValueKey('memoir_share_button')));
        await _settleWithIo(tester);

        expect(find.byKey(const ValueKey('memoir_share_confirm_button')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('memoir_share_confirm_button')));
        await _pumpUntil(tester, () => shareCompleter.isCompleted);

        expect(shareCompleter.isCompleted, isTrue);
        final shared = await shareCompleter.future;
        expect(shared.file.path.endsWith('2026-12-12.md'), isTrue);
        expect(shared.subject, contains('2026-12-12'));
        final savedContents = shared.file.readAsStringSync();
        expect(savedContents, contains('# **Hello** world'));
      },
    );

    test('serializeMarkdown and prepareShareFile support hiding score and people reflections without mutating original', () async {
      final entry = await MemoirService.instance.finalizeEntry(
        date: DateTime(2026, 12, 11),
        bodyMarkdown: 'Walked by the coast at sunset.',
        score: 88,
        interactions: const [
          MemoirInteraction(
            profileId: 7,
            personName: 'Deniz',
            note: 'Super thoughtful conversation.',
          ),
        ],
      );

      final noScore = MemoirService.serializeMarkdown(
        entry,
        includeScore: false,
      );
      expect(noScore, isNot(contains('score:')));
      expect(noScore, contains('## Interactions'));
      expect(noScore, contains('Super thoughtful conversation.'));

      final noThoughts = MemoirService.serializeMarkdown(
        entry,
        includeInteractions: false,
      );
      expect(noThoughts, contains('score: 88'));
      expect(noThoughts, isNot(contains('## Interactions')));
      expect(noThoughts, isNot(contains('Super thoughtful conversation.')));

      final sanitizedFile = await MemoirService.instance.prepareShareFile(
        entry,
        includeScore: false,
        includeInteractions: false,
      );
      expect(sanitizedFile.path.endsWith('2026-12-11.md'), isTrue);
      expect(sanitizedFile.path, isNot(entry.filePath));
      final sanitizedContent = await sanitizedFile.readAsString();
      expect(sanitizedContent, contains('Walked by the coast at sunset.'));
      expect(sanitizedContent, isNot(contains('score:')));
      expect(sanitizedContent, isNot(contains('## Interactions')));
      expect(sanitizedContent, isNot(contains('Deniz')));

      // Original locked file remains completely intact.
      final originalContent = await File(entry.filePath).readAsString();
      expect(originalContent, contains('score: 88'));
      expect(originalContent, contains('## Interactions'));
      expect(originalContent, contains('Super thoughtful conversation.'));
    });

    testWidgets(
      'Share Memoir privacy sheet hides score and people reflections from exported .md',
      (WidgetTester tester) async {
        final shareCompleter = Completer<File>();
        MemoirService.instance.configureForTesting(
          directory: tempDir,
          clock: () => DateTime(2026, 12, 12, 21, 0),
          shareCallback: (file, subject) async {
            if (!shareCompleter.isCompleted) {
              shareCompleter.complete(file);
            }
          },
        );

        final finalized = await tester.runAsync(
          () => MemoirService.instance.finalizeEntry(
            date: DateTime(2026, 12, 11),
            bodyMarkdown: 'Productive day at the studio.',
            score: 94,
            interactions: const [
              MemoirInteraction(
                profileId: 1,
                personName: 'Alex Mercer',
                note: 'Secretly reminded me of our old startup.',
              ),
            ],
          ),
        );
        expect(finalized, isNotNull);

        await tester.pumpWidget(_buildMemoirApp());
        await _settleWithIo(tester);

        // Navigate back to 2026-12-11 (finalized entry).
        await tester.tap(find.byKey(const ValueKey('memoir_prev_button')));
        await _settleWithIo(tester);
        expect(find.text('94 / 100'), findsOneWidget);

        // Open Share sheet and toggle BOTH privacy switches ON.
        await tester.tap(find.byKey(const ValueKey('memoir_share_button')));
        await _settleWithIo(tester);

        await tester.tap(
          find.byKey(const ValueKey('memoir_share_hide_score_switch')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('memoir_share_hide_interactions_switch')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('memoir_share_confirm_button')),
        );
        await _pumpUntil(tester, () => shareCompleter.isCompleted);

        expect(shareCompleter.isCompleted, isTrue);
        final sharedFile = await shareCompleter.future;
        expect(sharedFile.path.endsWith('2026-12-11.md'), isTrue);
        final exported = sharedFile.readAsStringSync();
        expect(exported, contains('Productive day at the studio.'));
        expect(exported, isNot(contains('score:')));
        expect(exported, isNot(contains('94')));
        expect(exported, isNot(contains('## Interactions')));
        expect(exported, isNot(contains('Secretly reminded me')));

        // Confirm locked source file is untouched.
        final source = File(finalized!.filePath).readAsStringSync();
        expect(source, contains('score: 94'));
        expect(source, contains('Secretly reminded me'));
      },
    );
  });

  group('Chunk 4: @ mentions, Interaction Map, /100 input & permanent lock', () {
    testWidgets(
      'full finalize pipeline with @mention, hybrid scan, add/remove people, /100 validation, lock warning, and locked view',
      (WidgetTester tester) async {
        final db = DatabaseHelper.instance;
        final alexId = await db.saveProfile(
          const UserProfile(
            profileHash: 'hash_alex',
            name: 'Alex Mercer',
            phoneNumber: '+1 555 1001',
            createdAt: 1,
            updatedAt: 1,
          ),
        );
        await db.saveProfile(
          const UserProfile(
            profileHash: 'hash_seyma',
            name: 'Şeyma Kaya',
            nickname: 'Seym',
            phoneNumber: '+90 555 1002',
            createdAt: 1,
            updatedAt: 1,
          ),
        );

        await tester.pumpWidget(_buildMemoirApp());
        await _settleWithIo(tester);

        // Type "@am" (fuzzy initials!) to trigger vertical fuzzy-finder mention popup.
        final inputFinder = find.byKey(const ValueKey('memoir_markdown_input'));
        await tester.enterText(inputFinder, 'Met @am');
        await tester.pump();

        expect(find.byKey(const ValueKey('memoir_mention_popup')), findsOneWidget);
        final alexOption = find.byKey(ValueKey('memoir_mention_option_$alexId'));
        expect(alexOption, findsOneWidget);
        await tester.tap(alexOption);
        await tester.pump();

        final tf = tester.widget<TextField>(inputFinder);
        expect(tf.controller!.text, 'Met @Alex Mercer ');

        // Also mention Şeyma via nickname without @ (caught by hybrid scanner).
        await tester.enterText(
          inputFinder,
          'Met @Alex Mercer and had coffee with Seym!',
        );
        await tester.pump();

        // Tap Finalize -> Step 1: Interaction Map opens with BOTH detected people.
        await tester.tap(find.byKey(const ValueKey('memoir_finalize_button')));
        await _settleWithIo(tester);

        expect(find.text('Interaction Map'), findsOneWidget);
        expect(find.text('Alex Mercer'), findsOneWidget);
        expect(find.text('Şeyma Kaya'), findsOneWidget);

        // Add reflection note for Alex, remove Şeyma, add custom person "Deniz".
        await tester.enterText(
          find.byKey(const ValueKey('memoir_interaction_note_0')),
          'Great energy during brainstorm.',
        );
        await tester.tap(
          find.byKey(const ValueKey('memoir_interaction_remove_1')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Şeyma Kaya'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('memoir_add_person_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('memoir_custom_person_input')),
          'Deniz',
        );
        await tester.tap(
          find.byKey(const ValueKey('memoir_add_person_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Deniz'), findsOneWidget);

        // Continue to Step 2: Score / 100 input (no slider, no emojis).
        await tester.tap(
          find.byKey(const ValueKey('memoir_continue_to_score_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Score Your Day'), findsOneWidget);
        expect(find.byType(Slider), findsNothing);

        // Out-of-range value "105" shows validation error and disables Review & Lock.
        final scoreInput = find.byKey(const ValueKey('memoir_score_input'));
        await tester.enterText(scoreInput, '105');
        await tester.pump();
        expect(find.text('Enter a number between 0 and 100.'), findsOneWidget);
        final disabledReviewBtn = tester.widget<FilledButton>(
          find.byKey(const ValueKey('memoir_review_lock_button')),
        );
        expect(disabledReviewBtn.onPressed, isNull);

        // Valid score "91" enables Review & Lock.
        await tester.enterText(scoreInput, '91');
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('memoir_review_lock_button')));
        await tester.pumpAndSettle();

        // Step 3: Permanent Lock Warning appears.
        expect(find.text('Lock This Memoir Permanently?'), findsOneWidget);

        // Confirm permanent lock.
        await tester.tap(find.byKey(const ValueKey('memoir_lock_confirm_button')));
        await _settleWithIo(tester);

        // Finalizing today switches directly to the Monthly Score Sheet showing 91!
        expect(find.text('Monthly Score Sheet'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('memoir_day_2026-12-12')),
            matching: find.text('91'),
          ),
          findsOneWidget,
        );

        // Tapping today opens the locked unified view (no editor, no finalize button).
        await tester.tap(find.byKey(const ValueKey('memoir_day_2026-12-12')));
        await _settleWithIo(tester);
        expect(find.byKey(const ValueKey('memoir_markdown_input')), findsNothing);
        expect(find.byKey(const ValueKey('memoir_finalize_button')), findsNothing);
        expect(find.text('91 / 100'), findsOneWidget);
        expect(find.text('Locked'), findsOneWidget);
        expect(find.text('Alex Mercer'), findsOneWidget);
        expect(find.text('Great energy during brainstorm.'), findsOneWidget);
        expect(find.text('Deniz'), findsOneWidget);

        // Verify persisted .md file contains frontmatter + parsed Interactions.
        final reloaded = (await tester.runAsync(
          () => MemoirService.instance.loadEntry(DateTime(2026, 12, 12)),
        ))!;
        expect(reloaded.isFinalized, isTrue);
        expect(reloaded.score, 91);
        expect(reloaded.interactions.length, 2);
        expect(reloaded.interactions.first.profileId, alexId);
        expect(
          reloaded.interactions.first.note,
          'Great energy during brainstorm.',
        );
        ProteinBar.dismiss();
      },
    );

    testWidgets(
      'skipping optional Interaction Map finalizes with empty interactions',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildMemoirApp());
        await _settleWithIo(tester);

        await tester.enterText(
          find.byKey(const ValueKey('memoir_markdown_input')),
          'Quiet solo reading day.',
        );
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey('memoir_finalize_button')));
        await _settleWithIo(tester);

        // Skip Interaction Map directly.
        await tester.tap(
          find.byKey(const ValueKey('memoir_skip_interactions_button')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('memoir_score_input')),
          '75',
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('memoir_review_lock_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('memoir_lock_confirm_button')));
        await _settleWithIo(tester);

        final saved = (await tester.runAsync(
          () => MemoirService.instance.loadEntry(DateTime(2026, 12, 12)),
        ))!;
        expect(saved.isFinalized, isTrue);
        expect(saved.score, 75);
        expect(saved.interactions, isEmpty);
        ProteinBar.dismiss();
      },
    );

    testWidgets(
      'time lock hides today input before 9 PM, allows past dates, and unlocks reactively when preference changes',
      (WidgetTester tester) async {
        MemoirService.instance.configureForTesting(
          directory: tempDir,
          clock: () => DateTime(2026, 12, 12, 18, 0),
        );

        await tester.pumpWidget(_buildMemoirApp());
        await _settleWithIo(tester);

        // Before 9 PM: today is time-locked; editor & finalize controls are hidden.
        expect(find.byKey(const ValueKey('memoir_time_locked_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('memoir_markdown_input')), findsNothing);
        expect(find.byKey(const ValueKey('memoir_finalize_button')), findsNothing);
        expect(find.text('Unlocks in 3h 0m'), findsOneWidget);

        // Stepping back to yesterday unlocks the editor for retroactive entry.
        await tester.tap(find.byKey(const ValueKey('memoir_prev_button')));
        await _settleWithIo(tester);
        expect(find.byKey(const ValueKey('memoir_time_locked_card')), findsNothing);
        expect(find.byKey(const ValueKey('memoir_markdown_input')), findsOneWidget);

        // Returning to today shows lock again, then changing unlock time to 18:00 unlocks immediately.
        await tester.tap(find.byKey(const ValueKey('memoir_next_button')));
        await _settleWithIo(tester);
        expect(find.byKey(const ValueKey('memoir_time_locked_card')), findsOneWidget);

        await PreferencesService.instance.setMemoirLock(
          enabled: true,
          hour: 18,
          minute: 0,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('memoir_time_locked_card')), findsNothing);
        expect(find.byKey(const ValueKey('memoir_markdown_input')), findsOneWidget);
      },
    );
  });
}
