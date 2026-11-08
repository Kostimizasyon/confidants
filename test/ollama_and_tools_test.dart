import 'package:confidants/data_models/ai_model_config.dart';
import 'package:confidants/frontend/settings_page/settings_page.dart';
import 'package:confidants/frontend/util/proteinbar.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:confidants/services/ai_tools_service.dart';
import 'package:confidants/services/ollama_service.dart';
import 'package:confidants/services/preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildSettingsTestApp() {
  return const MaterialApp(
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: SettingsPage(),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'ai_opt_in_enabled': true,
      'ai_selected_model_id': AiModelConfig.idQwen25HalfB,
      'ai_installed_model_ids': <String>[],
    });
    await PreferencesService.instance.init();
    await PreferencesService.instance.setAiEnabled(true);
    await PreferencesService.instance.setSelectedModelId(
      AiModelConfig.idQwen25HalfB,
    );
    await PreferencesService.instance.setInstalledModels(<String>{});
    OllamaService.instance.setWifiOverrideForTesting(null);
  });

  tearDown(() {
    OllamaService.instance.setWifiOverrideForTesting(null);
  });

  group('Ollama model install, Wi-Fi warning, swap & delete tests', () {
    testWidgets(
      'warns user when not on Wi-Fi before installing model, then switches to Delete button after install',
      (WidgetTester tester) async {
        OllamaService.instance.setWifiOverrideForTesting(false);

        await tester.pumpWidget(_buildSettingsTestApp());
        await tester.pumpAndSettle();

        // Install button is visible for uninstalled model
        final installBtn = find.byKey(const ValueKey('install_model_button'));
        expect(installBtn, findsOneWidget);
        expect(
          find.byKey(const ValueKey('delete_model_button')),
          findsNothing,
        );

        await tester.ensureVisible(installBtn);
        await tester.tap(installBtn);
        await tester.pumpAndSettle();

        // Wi-Fi warning dialog appears
        expect(find.text('Not Connected to Wi-Fi'), findsOneWidget);

        // Confirm download anyway
        final confirmBtn = find.byKey(
          const ValueKey('wifi_warning_confirm_button'),
        );
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        // Model is now marked installed and Delete button is shown
        expect(
          PreferencesService.instance.isModelInstalled(
            AiModelConfig.idQwen25HalfB,
          ),
          isTrue,
        );
        expect(
          find.byKey(const ValueKey('delete_model_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('install_model_button')),
          findsNothing,
        );
        ProteinBar.dismiss();
      },
    );

    testWidgets(
      'swapping from an installed model asks to delete old model, and swapping to an already-installed model does not reinstall and triggers app refresh',
      (WidgetTester tester) async {
        OllamaService.instance.setWifiOverrideForTesting(true);
        // Mark both Qwen 0.5B and SmolLM2 360M as installed
        await PreferencesService.instance.setInstalledModels({
          AiModelConfig.idQwen25HalfB,
          AiModelConfig.idSmolLm2,
        });

        final initialRefreshRev =
            PreferencesService.instance.appRefreshRevision.value;

        await tester.pumpWidget(_buildSettingsTestApp());
        await tester.pumpAndSettle();

        // Open dropdown and select SmolLM2 360M (which is already installed)
        final dropdown = find.byKey(
          const ValueKey('model_dropdown_${AiModelConfig.idQwen25HalfB}'),
        );
        await tester.ensureVisible(dropdown);
        await tester.tap(dropdown);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey('model_dropdown_item_${AiModelConfig.idSmolLm2}'),
          ).last,
        );
        await tester.pumpAndSettle();

        // App refresh was triggered and model switched without reinstalling
        expect(
          PreferencesService.instance.selectedModelId,
          AiModelConfig.idSmolLm2,
        );
        expect(
          PreferencesService.instance.appRefreshRevision.value,
          greaterThan(initialRefreshRev),
        );

        // Prompt asks whether to delete the old model (Qwen2.5 0.5B)
        expect(find.text('Delete Previous Model?'), findsOneWidget);

        final deleteOldBtn = find.byKey(
          const ValueKey('delete_old_model_button'),
        );
        await tester.tap(deleteOldBtn);
        await tester.pumpAndSettle();

        // Old model is deleted, new model remains installed
        expect(
          PreferencesService.instance.isModelInstalled(
            AiModelConfig.idQwen25HalfB,
          ),
          isFalse,
        );
        expect(
          PreferencesService.instance.isModelInstalled(
            AiModelConfig.idSmolLm2,
          ),
          isTrue,
        );
        ProteinBar.dismiss();
      },
    );
  });

  group('AiToolsService SQLite & JSON tool definitions', () {
    test('exposes both SQLite and JSON context query tools for Ollama', () {
      final toolNames = AiToolsService.ollamaToolsSchema
          .map((t) => (t['function'] as Map<String, dynamic>)['name'] as String)
          .toList();

      expect(
        toolNames,
        containsAll([
          'query_sqlite_confidants',
          'get_sqlite_confidant_by_name',
          'query_json_context_chunks',
          'list_all_confidants_summary',
        ]),
      );
    });
  });
}
