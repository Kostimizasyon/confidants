import 'dart:io';
import 'package:confidants/data_models/contact_item.dart';
import 'package:confidants/frontend/dialer_page/util/dial_pad.dart';
import 'package:confidants/frontend/util/contact_picker_dialog.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:confidants/main.dart';
import 'package:confidants/services/database_helper.dart';
import 'package:confidants/services/memoir_service.dart';
import 'package:confidants/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.init();
    tempDir = await Directory.systemTemp.createTemp('confidants_widget_test_');
    await DatabaseHelper.instance.setDatabasePathForTesting(
      inMemoryDatabasePath,
    );
    MemoirService.instance.configureForTesting(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 12, 12, 0),
    );
  });

  tearDown(() async {
    MemoirService.instance.resetForTesting();
    await DatabaseHelper.instance.setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('ConfidantsApp renders AuthGuardScreen / NavigationShell', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ConfidantsApp());
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ConfidantsApp), findsOneWidget);
  });

  testWidgets('NavigationShell renders floating capsule bar and switches tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ConfidantsApp());
    await tester.pump(const Duration(milliseconds: 300));

    // Verify floating capsule navigation bar tabs
    expect(find.text('Keypad'), findsWidgets);
    expect(find.text('Confidants'), findsWidgets);
    expect(find.text('Memoir'), findsWidgets);
    expect(find.text('Chat'), findsWidgets);

    // Tap on Confidants tab
    await tester.tap(find.text('Confidants').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(LucideIcons.bookUser), findsWidgets);

    // Tap on Memoir tab
    await tester.tap(find.text('Memoir').last);
    await tester.pump(const Duration(milliseconds: 300));

    // Tap on Chat tab
    await tester.tap(find.text('Chat').last);
    await tester.pump(const Duration(milliseconds: 300));

    // Tap back on Keypad tab
    await tester.tap(find.text('Keypad').last);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('ContactPickerDialog renders Import All button and invokes callback', (
    WidgetTester tester,
  ) async {
    var importAllCalled = false;
    final contacts = [
      const ContactItem(displayName: 'Alice', phoneNumber: '+1 555 0101'),
      const ContactItem(displayName: 'Bob', phoneNumber: '+1 555 0102'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ContactPickerDialog(
            contacts: contacts,
            onImportAll: () => importAllCalled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Import All (2)'), findsOneWidget);
    await tester.tap(find.text('Import All (2)'));
    await tester.pumpAndSettle();
    expect(importAllCalled, isTrue);
  });

  testWidgets('system Back navigates within tabs and tab history before exiting', (
    WidgetTester tester,
  ) async {
    MemoirService.instance.configureForTesting(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 12, 21, 30),
    );

    await tester.pumpWidget(const ConfidantsApp());
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pump(const Duration(milliseconds: 300));

    // At root Keypad tab with keypad closed, PopScope allows OS exit.
    PopScope<Object?> rootPopScope() => tester.widget<PopScope<Object?>>(
      find.byKey(const ValueKey('navigation_shell_pop_scope')),
    );
    expect(rootPopScope().canPop, isTrue);

    // 1. Open Keypad on DialerPage -> system Back closes keypad instead of exiting.
    await tester.tap(find.byType(FloatingActionButton).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DialPad), findsOneWidget);
    expect(rootPopScope().canPop, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DialPad), findsNothing);
    expect(rootPopScope().canPop, isTrue);

    // 2. Navigate Keypad -> Confidants -> Search -> Memoir -> Month -> Year -> Chat.
    await tester.tap(find.text('Confidants').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

    await tester.tap(find.byIcon(LucideIcons.search).last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );

    // Back closes search on Confidants first, staying on tab 1.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(TextField),
      ),
      findsNothing,
    );
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

    // Switch to Memoir and drill Day -> Month -> Year.
    await tester.tap(find.text('Memoir').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);

    await tester.tap(find.byKey(const ValueKey('memoir_date_pill')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Monthly Score Sheet'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('memoir_date_pill')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('memoir_year_grid_2026')), findsOneWidget);

    // Switch to Chat tab (3).
    await tester.tap(find.text('Chat').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 3);

    // Back #1: Chat (3) -> Memoir (2) (still on Year grid).
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
    expect(find.byKey(const ValueKey('memoir_year_grid_2026')), findsOneWidget);

    // Back #2: Memoir Year grid -> Month Score Sheet.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
    expect(find.text('Monthly Score Sheet'), findsOneWidget);

    // Back #3: Memoir Month Score Sheet -> Day Entry.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);
    expect(find.byKey(const ValueKey('memoir_day_view')), findsOneWidget);

    // Back #4: Memoir (2) -> Confidants (1).
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

    // Back #5: Confidants (1) -> Keypad (0), and root now allows OS exit again!
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);
    expect(rootPopScope().canPop, isTrue);
  });
}
