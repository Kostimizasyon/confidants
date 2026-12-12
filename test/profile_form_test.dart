import 'package:confidants/data_models/user_profile.dart';
import 'package:confidants/frontend/profiles_page/profile_detail_page.dart';
import 'package:confidants/frontend/profiles_page/util/profile_form.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

Widget _buildTestApp({required Widget child}) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: child,
      ),
    ),
  );
}

void main() {
  group('ProfileForm add to phone contacts check button tests', () {
    testWidgets('shows check button when isNew is true and propagates state onSave', (
      WidgetTester tester,
    ) async {
      UserProfile? savedProfile;
      bool? savedAddToPhonebook;

      final emptyProfile = UserProfile.empty(profileHash: 'hash123');

      await tester.pumpWidget(
        _buildTestApp(
          child: ProfileForm(
            initialProfile: emptyProfile,
            isNew: true,
            onSave: (profile, {bool addToDeviceContacts = false}) {
              savedProfile = profile;
              savedAddToPhonebook = addToDeviceContacts;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check button should be rendered
      final checkboxFinder = find.byType(Checkbox);
      expect(checkboxFinder, findsOneWidget);

      // Scroll into view if needed and verify initial state
      await tester.ensureVisible(checkboxFinder);
      await tester.pumpAndSettle();

      Checkbox checkbox = tester.widget(checkboxFinder);
      expect(checkbox.value, isFalse);

      // Tap to check
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      checkbox = tester.widget(checkboxFinder);
      expect(checkbox.value, isTrue);

      // Enter a name so submit succeeds
      final nameField = find.byType(TextField).first;
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Alice');
      await tester.pumpAndSettle();

      // Tap Save Profile button
      final saveButton = find.byType(FilledButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(savedProfile, isNotNull);
      expect(savedProfile!.name, 'Alice');
      expect(savedAddToPhonebook, isTrue);
    });

    testWidgets('does not show check button when isNew is false and profile has id', (
      WidgetTester tester,
    ) async {
      final existingProfile = UserProfile(
        id: 1,
        profileHash: 'hash456',
        name: 'Bob',
        phoneNumber: '1234567890',
        createdAt: 0,
        updatedAt: 0,
      );

      await tester.pumpWidget(
        _buildTestApp(
          child: ProfileForm(
            initialProfile: existingProfile,
            isNew: false,
            onSave: (profile, {bool addToDeviceContacts = false}) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check button should not be present
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('ProfileDetailPage starts in island view mode and transitions to clickable fields on Edit tap', (
      WidgetTester tester,
    ) async {
      const existingProfile = UserProfile(
        id: 2,
        profileHash: 'hash789',
        name: 'Annem',
        phoneNumber: '+905551112233',
        createdAt: 0,
        updatedAt: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProfileDetailPage.edit(profile: existingProfile),
        ),
      );
      await tester.pumpAndSettle();

      // Starts in read-only island view mode: displays name & formatted phone without TextFields
      expect(find.text('Annem'), findsOneWidget);
      expect(find.text('+90 555 111 22 33'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      // Tap the Edit button in the floating bottom capsule bar
      final editBtn = find.byIcon(LucideIcons.pencil);
      expect(editBtn, findsOneWidget);
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      // Fields transition in-place to clickable TextFields and phone formats live
      expect(find.byType(TextField), findsWidgets);
      final phoneField = find.widgetWithText(TextField, 'Phone Number');
      expect(phoneField, findsOneWidget);
      await tester.enterText(phoneField, '+905556661122');
      await tester.pump();
      expect(
        tester.widget<TextField>(phoneField).controller?.text,
        '+90 555 666 11 22',
      );
    });

    testWidgets('stacks items in Likes, Important Dates, and Important Events and saves them', (
      WidgetTester tester,
    ) async {
      UserProfile? savedProfile;
      final emptyProfile = UserProfile.empty(profileHash: 'hash_stack');

      await tester.pumpWidget(
        _buildTestApp(
          child: ProfileForm(
            initialProfile: emptyProfile,
            isNew: true,
            onSave: (profile, {bool addToDeviceContacts = false}) {
              savedProfile = profile;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter name
      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Clara');
      await tester.pumpAndSettle();

      // Find the Likes TextField by its label text and stack two items
      final likesField = find.widgetWithText(TextField, 'Likes');
      await tester.ensureVisible(likesField);
      await tester.enterText(likesField, 'Matcha');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // 'Matcha' is now stacked above the input field
      expect(find.text('Matcha'), findsOneWidget);

      await tester.enterText(likesField, 'Vinyl records');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Vinyl records'), findsOneWidget);

      // Find Important Dates and Important Events fields
      final datesField = find.widgetWithText(TextField, 'Important Dates');
      await tester.ensureVisible(datesField);
      await tester.enterText(datesField, '2026-05-14 — Anniversary');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final eventsField = find.widgetWithText(TextField, 'Important Events');
      await tester.ensureVisible(eventsField);
      await tester.enterText(eventsField, 'Graduated architecture school');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Tap Save Profile button
      final saveButton = find.byType(FilledButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(savedProfile, isNotNull);
      expect(savedProfile!.likes, ['Matcha', 'Vinyl records']);
      expect(savedProfile!.importantDates, ['2026-05-14 — Anniversary']);
      expect(savedProfile!.importantEvents, ['Graduated architecture school']);
    });

    testWidgets('raw numeric birthday input formats live and normalizes to ISO YYYY-MM-DD on save', (
      WidgetTester tester,
    ) async {
      expect(BirthdayDateHelper.formatTyping('15041998'), '15-04-1998');
      expect(BirthdayDateHelper.normalizeToIso('15041998'), '1998-04-15');
      expect(BirthdayDateHelper.formatTyping('19980415'), '1998-04-15');
      expect(BirthdayDateHelper.normalizeToIso('19980415'), '1998-04-15');

      UserProfile? savedProfile;
      final emptyProfile = UserProfile.empty(profileHash: 'hash_bday');

      await tester.pumpWidget(
        _buildTestApp(
          child: ProfileForm(
            initialProfile: emptyProfile,
            isNew: true,
            onSave: (profile, {bool addToDeviceContacts = false}) {
              savedProfile = profile;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Deniz');
      await tester.pumpAndSettle();

      final bdayField = find.byKey(const ValueKey('birthday_text_field'));
      await tester.ensureVisible(bdayField);
      await tester.enterText(bdayField, '15041998');
      await tester.pumpAndSettle();

      final bdayWidget = tester.widget<TextField>(bdayField);
      expect(bdayWidget.controller?.text, '15-04-1998');

      final saveButton = find.byType(FilledButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(savedProfile, isNotNull);
      expect(savedProfile!.birthday, '1998-04-15');
    });
  });
}
