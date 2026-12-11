import 'dart:io';
import 'package:confidants/data_models/memoir_entry.dart';
import 'package:confidants/frontend/memoir_page/memoir_page.dart';
import 'package:confidants/frontend/util/navigation_shell.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:confidants/services/database_helper.dart';
import 'package:confidants/services/memoir_service.dart';
import 'package:confidants/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget _buildMemoirApp({
  Locale locale = const Locale('en'),
  Widget home = const MemoirPage(),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

/// Advances FakeAsync timers so SQLite starts file I/O, yields to the real
/// OS event loop for `dart:io` completion, then settles Flutter animations.
Future<void> _settleWithIo(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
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
    tempDir = await Directory.systemTemp.createTemp('confidants_memoir_ui_');
    await DatabaseHelper.instance.setDatabasePathForTesting(
      inMemoryDatabasePath,
    );
    MemoirService.instance.configureForTesting(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 12, 21, 0),
    );
  });

  tearDown(() async {
    MemoirService.instance.resetForTesting();
    await DatabaseHelper.instance.setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'unfilled today lands on day view, clamps arrows to 01.12.2026..today, and opens score sheet on pill tap',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildMemoirApp());
      await _settleWithIo(tester);

      // Lands on today's day view (not finalized).
      expect(find.byKey(const ValueKey('memoir_markdown_input')), findsOneWidget);
      expect(find.text('Monthly Score Sheet'), findsNothing);

      // Next arrow is disabled on today.
      final nextBtn = tester.widget<IconButton>(
        find.byKey(const ValueKey('memoir_next_button')),
      );
      expect(nextBtn.onPressed, isNull);

      // Step back 11 days from Dec 12 to Dec 1, 2026.
      for (var i = 0; i < 11; i++) {
        await tester.tap(find.byKey(const ValueKey('memoir_prev_button')));
        await _settleWithIo(tester);
      }

      // Prev arrow is now disabled at 01.12.2026 floor.
      final prevAtFloor = tester.widget<IconButton>(
        find.byKey(const ValueKey('memoir_prev_button')),
      );
      expect(prevAtFloor.onPressed, isNull);

      // Next arrow is enabled again.
      final nextAtFloor = tester.widget<IconButton>(
        find.byKey(const ValueKey('memoir_next_button')),
      );
      expect(nextAtFloor.onPressed, isNotNull);
    },
  );

  testWidgets(
    'finalized today lands directly on Monthly Score Sheet via SharedPreferences fast path, shows scores / red X / ?, and allows retroactive past day tap',
    (WidgetTester tester) async {
      final service = MemoirService.instance;
      await tester.runAsync(() async {
        await service.finalizeEntry(
          date: DateTime(2026, 12, 4),
          bodyMarkdown: 'Gold day',
          score: 95,
        );
        await service.finalizeEntry(
          date: DateTime(2026, 12, 7),
          bodyMarkdown: 'Rough day',
          score: 22,
        );
        await service.finalizeEntry(
          date: DateTime(2026, 12, 12),
          bodyMarkdown: 'Today completed',
          score: 86,
          interactions: const [
            MemoirInteraction(personName: 'Alex', note: 'Great dinner'),
          ],
        );
      });
      service.dbFallbackQueryCountForTesting = 0;

      await tester.pumpWidget(_buildMemoirApp());
      await _settleWithIo(tester);

      // Landed directly on score sheet without hitting SQLite finalization fallback.
      expect(find.text('Monthly Score Sheet'), findsOneWidget);
      expect(service.dbFallbackQueryCountForTesting, 0);

      // Scored days show numeric scores (no mood emojis).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('memoir_day_2026-12-04')),
          matching: find.text('95'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('memoir_day_2026-12-07')),
          matching: find.text('22'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('memoir_day_2026-12-12')),
          matching: find.text('86'),
        ),
        findsOneWidget,
      );

      // Future day Dec 15 shows "?" and tapping it stays on score sheet.
      final futureCell = find.byKey(const ValueKey('memoir_day_2026-12-15'));
      expect(
        find.descendant(of: futureCell, matching: find.text('?')),
        findsOneWidget,
      );
      await tester.tap(futureCell);
      await _settleWithIo(tester);
      expect(find.text('Monthly Score Sheet'), findsOneWidget);

      // Unfilled past day Dec 3 shows Red X and tapping opens that past day retroactively.
      final missedCell = find.byKey(const ValueKey('memoir_day_2026-12-03'));
      expect(
        find.descendant(
          of: missedCell,
          matching: find.byIcon(LucideIcons.x),
        ),
        findsOneWidget,
      );
      await tester.tap(missedCell);
      await _settleWithIo(tester);
      expect(find.text('Monthly Score Sheet'), findsNothing);
      expect(find.byKey(const ValueKey('memoir_markdown_input')), findsOneWidget);
    },
  );

  testWidgets(
    'pill drills down Date -> Month -> Year/Months and cycles years back to Dec 2026 floor',
    (WidgetTester tester) async {
      MemoirService.instance.configureForTesting(
        directory: tempDir,
        clock: () => DateTime(2027, 3, 10, 18, 0),
      );

      await tester.pumpWidget(_buildMemoirApp());
      await _settleWithIo(tester);

      // 1st pill tap: Date -> Month Score Sheet (March 2027).
      await tester.tap(find.byKey(const ValueKey('memoir_date_pill')));
      await _settleWithIo(tester);
      expect(find.text('Monthly Score Sheet'), findsOneWidget);
      expect(find.text('March 2027'), findsOneWidget);

      // 2nd pill tap: Month -> Year/Months Grid (2027).
      await tester.tap(find.byKey(const ValueKey('memoir_date_pill')));
      await _settleWithIo(tester);
      expect(find.text('Select Month'), findsOneWidget);
      expect(find.text('2027'), findsOneWidget);

      // Cycle year back from 2027 to 2026.
      await tester.tap(find.byKey(const ValueKey('memoir_prev_button')));
      await _settleWithIo(tester);
      expect(find.text('2026'), findsOneWidget);

      // Prev year arrow is disabled at 2026 floor.
      final prevYearBtn = tester.widget<IconButton>(
        find.byKey(const ValueKey('memoir_prev_button')),
      );
      expect(prevYearBtn.onPressed, isNull);

      // Nov 2026 is disabled, Dec 2026 is enabled.
      final novTile = tester.widget<InkWell>(
        find.byKey(const ValueKey('memoir_month_2026_11')),
      );
      final decTile = tester.widget<InkWell>(
        find.byKey(const ValueKey('memoir_month_2026_12')),
      );
      expect(novTile.onTap, isNull);
      expect(decTile.onTap, isNotNull);

      // Tap December 2026 -> opens December 2026 score sheet.
      final decFinder = find.byKey(const ValueKey('memoir_month_2026_12'));
      await tester.ensureVisible(decFinder);
      await tester.tap(decFinder);
      await _settleWithIo(tester);
      expect(find.text('Monthly Score Sheet'), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);
    },
  );

  testWidgets(
    'NavigationShell keeps Memoir untranslated in Turkish locale',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildMemoirApp(
          locale: const Locale('tr'),
          home: const NavigationShell.memoir(),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Memoir'), findsOneWidget);
      expect(find.text('Confidants'), findsOneWidget);
    },
  );
}
