import 'dart:io';
import 'package:confidants/frontend/settings_page/settings_page.dart';
import 'package:confidants/frontend/util/navigation_shell.dart';
import 'package:confidants/frontend/util/proteinbar.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:confidants/services/database_helper.dart';
import 'package:confidants/services/memoir_notification_service.dart';
import 'package:confidants/services/memoir_service.dart';
import 'package:confidants/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

Widget _buildSettingsApp({Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: const SettingsPage(),
  );
}

void main() {
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tzdata.initializeTimeZones();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PreferencesService.instance.init();
    tempDir = await Directory.systemTemp.createTemp('confidants_notif_test_');
    await DatabaseHelper.instance.setDatabasePathForTesting(
      inMemoryDatabasePath,
    );
    MemoirService.instance.configureForTesting(
      directory: tempDir,
      clock: () => DateTime(2026, 12, 12, 18, 0),
    );
    MemoirNotificationService.instance.resetForTesting();
  });

  tearDown(() async {
    ProteinBar.dismiss();
    MemoirNotificationService.instance.resetForTesting();
    MemoirService.instance.resetForTesting();
    await DatabaseHelper.instance.setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('MemoirNotificationService schedule calculation', () {
    test('schedules today when unfilled and before reminder time', () {
      final triggers = MemoirNotificationService.computeUpcomingTriggers(
        now: DateTime(2026, 12, 12, 18, 0),
        hour: 21,
        minute: 0,
        isTodayFinalized: false,
        location: tz.UTC,
      );

      expect(triggers.length, MemoirNotificationService.rollingWindowDays);
      expect(triggers.first, tz.TZDateTime.utc(2026, 12, 12, 21, 0));
      expect(triggers[1], tz.TZDateTime.utc(2026, 12, 13, 21, 0));
    });

    test('skips today when today is already finalized', () {
      final triggers = MemoirNotificationService.computeUpcomingTriggers(
        now: DateTime(2026, 12, 12, 18, 0),
        hour: 21,
        minute: 0,
        isTodayFinalized: true,
        location: tz.UTC,
      );

      expect(triggers.first, tz.TZDateTime.utc(2026, 12, 13, 21, 0));
    });

    test('skips today when reminder time already passed and handles year rollover', () {
      final afterTime = MemoirNotificationService.computeUpcomingTriggers(
        now: DateTime(2026, 12, 12, 21, 15),
        hour: 21,
        minute: 0,
        isTodayFinalized: false,
        location: tz.UTC,
      );
      expect(afterTime.first, tz.TZDateTime.utc(2026, 12, 13, 21, 0));

      final yearEnd = MemoirNotificationService.computeUpcomingTriggers(
        now: DateTime(2026, 12, 31, 19, 0),
        hour: 21,
        minute: 30,
        isTodayFinalized: true,
        location: tz.UTC,
      );
      expect(yearEnd.first, tz.TZDateTime.utc(2027, 1, 1, 21, 30));
    });

    test(
      'finalizing today automatically reschedules reminders to skip tonight',
      () async {
        List<tz.TZDateTime> lastScheduled = const <tz.TZDateTime>[];
        var cancelCalls = 0;

        MemoirNotificationService.instance.configureForTesting(
          clock: () => DateTime(2026, 12, 12, 18, 0),
          location: tz.UTC,
          onCancel: () => cancelCalls++,
          onSchedule: (dates, title, body) {
            lastScheduled = dates;
          },
        );

        await PreferencesService.instance.setMemoirLock(enabled: false);
        await PreferencesService.instance.setMemoirReminder(
          enabled: true,
          hour: 21,
          minute: 0,
        );
        await MemoirNotificationService.instance.syncSchedule();
        expect(lastScheduled.first, tz.TZDateTime.utc(2026, 12, 12, 21, 0));

        // Finalizing today cancels tonight's reminder and shifts start to Dec 13!
        await MemoirService.instance.finalizeEntry(
          date: DateTime(2026, 12, 12),
          bodyMarkdown: 'Done early today.',
          score: 85,
        );

        expect(cancelCalls, greaterThanOrEqualTo(2));
        expect(lastScheduled.first, tz.TZDateTime.utc(2026, 12, 13, 21, 0));
      },
    );
  });

  group('SettingsPage MemoirReminderTile', () {
    testWidgets(
      'denies toggle if notification permission is refused, enables & schedules when granted, and cancels when turned off',
      (WidgetTester tester) async {
        List<tz.TZDateTime> scheduled = const <tz.TZDateTime>[];
        String? scheduledTitle;
        var cancelCount = 0;

        MemoirNotificationService.instance.configureForTesting(
          permissionResult: false,
          clock: () => DateTime(2026, 12, 12, 18, 0),
          location: tz.UTC,
          onCancel: () => cancelCount++,
          onSchedule: (dates, title, body) {
            scheduled = dates;
            scheduledTitle = title;
          },
        );

        await tester.pumpWidget(_buildSettingsApp());
        await tester.pumpAndSettle();

        final reminderSwitch = find.byKey(
          const ValueKey('memoir_reminder_switch'),
        );
        final sharedTimeBtn = find.byKey(
          const ValueKey('memoir_schedule_time_button'),
        );
        expect(reminderSwitch, findsOneWidget);
        // Shared time button is visible because Memoir Time Lock defaults to ON.
        expect(sharedTimeBtn, findsOneWidget);

        // Permission denied -> stays OFF and shows ProteinBar error.
        await tester.ensureVisible(reminderSwitch);
        await tester.tap(reminderSwitch);
        await tester.pumpAndSettle();

        expect(PreferencesService.instance.memoirReminderEnabled, isFalse);
        expect(
          find.textContaining('Notification permission denied'),
          findsOneWidget,
        );
        expect(scheduled, isEmpty);
        ProteinBar.dismiss();

        // Grant permission -> toggles ON and schedules 14 days using shared clock.
        MemoirNotificationService.instance.configureForTesting(
          permissionResult: true,
          clock: () => DateTime(2026, 12, 12, 18, 0),
          location: tz.UTC,
          onCancel: () => cancelCount++,
          onSchedule: (dates, title, body) {
            scheduled = dates;
            scheduledTitle = title;
          },
        );

        await tester.tap(reminderSwitch);
        await tester.pumpAndSettle();

        expect(PreferencesService.instance.memoirReminderEnabled, isTrue);
        expect(sharedTimeBtn, findsOneWidget);
        expect(scheduled.length, MemoirNotificationService.rollingWindowDays);
        expect(scheduled.first, tz.TZDateTime.utc(2026, 12, 12, 21, 0));
        expect(scheduledTitle, 'Time for your Memoir');
        ProteinBar.dismiss();

        // Toggle OFF -> cancels scheduled reminders.
        final cancelsBeforeOff = cancelCount;
        await tester.tap(reminderSwitch);
        await tester.pumpAndSettle();

        expect(PreferencesService.instance.memoirReminderEnabled, isFalse);
        expect(cancelCount, greaterThan(cancelsBeforeOff));
        ProteinBar.dismiss();
      },
    );

    testWidgets(
      'Memoir Time Lock and Daily Reminder share one clock that hides only when both are off',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildSettingsApp());
        await tester.pumpAndSettle();

        expect(PreferencesService.instance.memoirLockEnabled, isTrue);
        expect(PreferencesService.instance.memoirHour, 21);
        expect(PreferencesService.instance.memoirLockHour, 21);
        expect(PreferencesService.instance.memoirReminderHour, 21);

        final lockSwitch = find.byKey(const ValueKey('memoir_lock_switch'));
        final sharedTimeBtn = find.byKey(
          const ValueKey('memoir_schedule_time_button'),
        );
        expect(lockSwitch, findsOneWidget);
        expect(sharedTimeBtn, findsOneWidget);

        // Toggle Lock OFF while Reminder is also OFF -> shared clock hides.
        await tester.ensureVisible(lockSwitch);
        await tester.pumpAndSettle();
        await tester.tap(lockSwitch);
        await tester.pumpAndSettle();

        expect(PreferencesService.instance.memoirLockEnabled, isFalse);
        expect(sharedTimeBtn, findsNothing);
        ProteinBar.dismiss();

        // Toggle Lock back ON -> shared clock reappears.
        await tester.tap(lockSwitch);
        await tester.pumpAndSettle();
        expect(PreferencesService.instance.memoirLockEnabled, isTrue);
        expect(sharedTimeBtn, findsOneWidget);

        // Updating shared clock updates BOTH lock and reminder hours together.
        await PreferencesService.instance.setMemoirTime(hour: 22, minute: 30);
        await tester.pumpAndSettle();
        expect(PreferencesService.instance.memoirLockHour, 22);
        expect(PreferencesService.instance.memoirLockMinute, 30);
        expect(PreferencesService.instance.memoirReminderHour, 22);
        expect(PreferencesService.instance.memoirReminderMinute, 30);
        ProteinBar.dismiss();
      },
    );

    testWidgets(
      'notification tap payload routes NavigationShell to Memoir or Chat tab and uses monochrome icon',
      (WidgetTester tester) async {
        expect(
          MemoirNotificationService.androidSmallIcon,
          '@drawable/ic_stat_confidants',
        );

        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: NavigationShell(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // Tapping Memoir reminder notification jumps to Memoir tab (index 2).
        MemoirNotificationService.instance.handleNotificationPayload(
          'memoir_daily_reminder',
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
          MemoirNotificationService.memoirTabIndex,
        );

        // Tapping model download completed notification jumps to Chat tab (index 3).
        MemoirNotificationService.instance.handleNotificationPayload('chat');
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          tester.widget<IndexedStack>(find.byType(IndexedStack)).index,
          MemoirNotificationService.chatTabIndex,
        );
      },
    );
  });
}
