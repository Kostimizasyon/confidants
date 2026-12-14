import 'dart:async';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'frontend/theme/app_theme.dart';
import 'frontend/util/auth_guard_screen.dart';
import 'services/export_service.dart';
import 'services/memoir_notification_service.dart';
import 'services/ollama_service.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PreferencesService.instance.init();
  // Reconcile exported AI context chunks, download notification bridge, and daily Memoir reminders.
  unawaited(ExportService.instance.syncAll());
  unawaited(OllamaService.instance.initNotificationBridge());
  unawaited(MemoirNotificationService.instance.init());
  runApp(const ConfidantsApp());
}

class ConfidantsApp extends StatelessWidget {
  const ConfidantsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: PreferencesService.instance.appRefreshRevision,
      builder: (context, revision, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: PreferencesService.instance.isDarkModeNotifier,
          builder: (context, isDarkMode, _) {
            return ValueListenableBuilder<Locale?>(
              valueListenable: PreferencesService.instance.localeNotifier,
              builder: (context, activeLocale, _) {
                return MaterialApp(
                  onGenerateTitle: (context) =>
                      AppLocalizations.of(context).appTitle,
                  debugShowCheckedModeBanner: false,
                  locale: activeLocale,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
                  home: const AuthGuardScreen(),
                );
              },
            );
          },
        );
      },
    );
  }
}
