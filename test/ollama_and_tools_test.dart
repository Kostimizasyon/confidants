import 'dart:io';
import 'package:confidants/data_models/ai_model_config.dart';
import 'package:confidants/frontend/chat_page/chat_page.dart';
import 'package:confidants/frontend/chat_page/util/chat_input_bar.dart';
import 'package:confidants/frontend/settings_page/settings_page.dart';
import 'package:confidants/frontend/util/proteinbar.dart';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:confidants/services/ai_service.dart';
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
    OllamaService.instance.setSimulateInstallForTesting(true);
    OllamaService.instance.setSimulateHoldInstallForTesting(false);
    OllamaService.instance.setSimulatedInstallFailureForTesting(null);
    OllamaService.instance.setModelsDirectoryForTesting(null);
  });

  tearDown(() {
    OllamaService.instance.setWifiOverrideForTesting(null);
    OllamaService.instance.setSimulateInstallForTesting(false);
    OllamaService.instance.setSimulateHoldInstallForTesting(false);
    OllamaService.instance.setSimulatedInstallFailureForTesting(null);
    OllamaService.instance.setModelsDirectoryForTesting(null);
    OllamaService.instance.setDownloadUrlOverrideForTesting(null);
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
        await tester.scrollUntilVisible(
          installBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(installBtn, findsOneWidget);
        expect(
          find.byKey(const ValueKey('delete_model_button')),
          findsNothing,
        );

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
        await tester.scrollUntilVisible(
          dropdown,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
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

  group('All 5 GGUF models & AiToolsService SQLite + JSON tools', () {
    test('all 5 models have valid GGUF download URLs, filenames, and tags', () {
      expect(AiModelConfig.allModelIds.length, 5);
      for (final id in AiModelConfig.allModelIds) {
        final cfg = AiModelConfig.resolve(selectedId: id);
        expect(cfg.id, id);
        expect(cfg.defaultFileName.endsWith('.gguf'), isTrue);
        expect(cfg.downloadUrl.startsWith('https://huggingface.co/'), isTrue);
        expect(cfg.ollamaTag.isNotEmpty, isTrue);
      }
    });

    test('exposes both llamadart and Ollama SQLite & JSON context query tools', () {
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

      final llamaDartTools = AiToolsService.instance.buildLlamaDartTools();
      expect(
        llamaDartTools.map((t) => t.name).toList(),
        containsAll([
          'query_sqlite_confidants',
          'get_sqlite_confidant_by_name',
          'query_json_context_chunks',
          'list_all_confidants_summary',
        ]),
      );
    });

    test('syncInstalledModels and deleteModel manage real .gguf files on disk', () async {
      OllamaService.instance.setSimulateInstallForTesting(false);
      final tempDir = await Directory.systemTemp.createTemp('confidants_models_test_');
      try {
        OllamaService.instance.setModelsDirectoryForTesting(tempDir);

        // Write a dummy >1KB .gguf file for Llama 3.2 1B
        final llamaFile =
            await OllamaService.instance.getModelFile(AiModelConfig.idLlama32OneB);
        await llamaFile.writeAsBytes(List<int>.filled(2048, 42));

        final synced = await OllamaService.instance.syncInstalledModels();
        expect(synced.contains(AiModelConfig.idLlama32OneB), isTrue);
        expect(
          await OllamaService.instance.isGgufFileDownloaded(AiModelConfig.idLlama32OneB),
          isTrue,
        );

        // Deleting the model deletes the .gguf file from disk
        await OllamaService.instance.deleteModel(AiModelConfig.idLlama32OneB);
        expect(await llamaFile.exists(), isFalse);
        expect(
          PreferencesService.instance.isModelInstalled(AiModelConfig.idLlama32OneB),
          isFalse,
        );
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    testWidgets(
      'explains why download failed in ProteinBar when download fails',
      (WidgetTester tester) async {
        OllamaService.instance.setWifiOverrideForTesting(true);
        OllamaService.instance.setSimulatedInstallFailureForTesting(
          'Server huggingface.co returned HTTP 503',
        );

        await tester.pumpWidget(_buildSettingsTestApp());
        await tester.pumpAndSettle();

        final installBtn = find.byKey(const ValueKey('install_model_button'));
        await tester.scrollUntilVisible(
          installBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(installBtn);
        await tester.pumpAndSettle();

        expect(
          OllamaService.instance.lastInstallError,
          'Server huggingface.co returned HTTP 503',
        );
        expect(
          find.text(
            'Model download failed: Server huggingface.co returned HTTP 503',
          ),
          findsOneWidget,
        );
        ProteinBar.dismiss();
      },
    );

    testWidgets(
      'ChatPage blocks user when no model is installed and rejects non-model chat',
      (WidgetTester tester) async {
        await PreferencesService.instance.setInstalledModels(<String>{});

        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: ChatPage(),
          ),
        );
        await tester.pumpAndSettle();

        // Chatbot shows block urging user to install a model and hides ChatInputBar
        expect(find.text('No AI Model Installed'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('chat_install_model_button')),
          findsOneWidget,
        );
        expect(find.byType(ChatInputBar), findsNothing);

        // Non-model chat is completely rejected by AiService
        expect(
          () => AiService.instance.generateResponse(
            userQuery: 'Hello',
            noContextMessage: 'No context',
          ),
          throwsStateError,
        );

        // Once the active model is installed, ChatInputBar becomes available
        await PreferencesService.instance.markModelInstalled(
          AiModelConfig.idQwen25HalfB,
        );
        await tester.pumpAndSettle();

        expect(find.text('No AI Model Installed'), findsNothing);
        expect(find.byType(ChatInputBar), findsOneWidget);
      },
    );

    testWidgets(
      'displays x / X MB progress and allows user to cancel download while installing',
      (WidgetTester tester) async {
        OllamaService.instance.setWifiOverrideForTesting(true);
        OllamaService.instance.setSimulateHoldInstallForTesting(true);

        await tester.pumpWidget(_buildSettingsTestApp());
        await tester.pumpAndSettle();

        final installBtn = find.byKey(const ValueKey('install_model_button'));
        await tester.scrollUntilVisible(
          installBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(installBtn);
        await tester.pump();

        // Shows detailed x / X MB progress and Cancel button
        expect(
          find.textContaining('221.0 MB / 491.0 MB'),
          findsOneWidget,
        );
        final cancelBtn = find.byKey(const ValueKey('cancel_download_button'));
        expect(cancelBtn, findsOneWidget);

        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();

        expect(find.text('Model download cancelled.'), findsOneWidget);
        expect(
          PreferencesService.instance.isModelInstalled(
            AiModelConfig.idQwen25HalfB,
          ),
          isFalse,
        );
        expect(find.byKey(const ValueKey('install_model_button')), findsOneWidget);
        ProteinBar.dismiss();
      },
    );
  });
}
