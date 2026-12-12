import 'dart:async';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../services/auth_service.dart';
import '../../services/memoir_notification_service.dart';
import '../../services/ollama_service.dart';
import '../../services/preferences_service.dart';
import '../theme/app_colors.dart';
import '../util/custom_app_bar.dart';
import '../util/l10n_extensions.dart';
import '../util/proteinbar.dart';
import 'util/memoir_reminder_tile.dart';
import 'util/model_selector_card.dart';
import 'util/settings_language_tile.dart';
import 'util/settings_toggle_tile.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final PreferencesService _prefs = PreferencesService.instance;
  final AuthService _authService = AuthService.instance;
  final OllamaService _ollama = OllamaService.instance;
  final MemoirNotificationService _memoirNotifications =
      MemoirNotificationService.instance;

  @override
  void initState() {
    super.initState();
    _ollama.syncInstalledModels();
  }

  Future<void> _handleLanguageChanged(String code) async {
    await _prefs.setLocaleCode(code);
    unawaited(_memoirNotifications.syncSchedule());
    if (!mounted) return;

    final targetL10n = _resolveTargetL10n(code);
    final langName = switch (code) {
      'en' => targetL10n.languageEnglish,
      'tr' => targetL10n.languageTurkish,
      _ => targetL10n.languageSystem,
    };
    ProteinBar.success(
      context,
      targetL10n.languageSwitchedToast(langName),
      icon: LucideIcons.globe,
    );
  }

  static AppLocalizations _resolveTargetL10n(String code) {
    if (code == 'en') return lookupAppLocalizations(const Locale('en'));
    if (code == 'tr') return lookupAppLocalizations(const Locale('tr'));

    final platformLocale = WidgetsBinding.instance.platformDispatcher.locale;
    if (platformLocale.languageCode == 'tr') {
      return lookupAppLocalizations(const Locale('tr'));
    }
    return lookupAppLocalizations(const Locale('en'));
  }

  Future<void> _handleFingerprintToggle(bool requestedValue) async {
    final l10n = context.l10n;

    if (requestedValue) {
      final available = await _authService.isBiometricsAvailable();
      if (!available) {
        if (!mounted) return;
        ProteinBar.fail(
          context,
          l10n.biometricsUnavailable,
        );
        return;
      }

      final verified = await _authService.authenticate(
        reason: l10n.authEnableReason,
      );
      if (!verified) return;
    }

    await _prefs.setRequireFingerprintLock(requestedValue);
  }

  Future<void> _handleMemoirReminderToggle(bool requestedValue) async {
    final l10n = context.l10n;
    if (requestedValue) {
      final granted = await _memoirNotifications.requestPermissions();
      if (!granted) {
        if (!mounted) return;
        ProteinBar.fail(context, l10n.memoirReminderPermissionDeniedToast);
        return;
      }
    }

    await _prefs.setMemoirReminder(enabled: requestedValue);
    await _memoirNotifications.syncSchedule();
    if (!mounted) return;

    if (requestedValue) {
      final formattedTime = TimeOfDay(
        hour: _prefs.memoirReminderHour,
        minute: _prefs.memoirReminderMinute,
      ).format(context);
      ProteinBar.success(
        context,
        l10n.memoirReminderEnabledToast(formattedTime),
        icon: LucideIcons.bellRing,
      );
    } else {
      ProteinBar.success(
        context,
        l10n.memoirReminderDisabledToast,
        icon: LucideIcons.bellOff,
      );
    }
  }

  Future<void> _handlePickMemoirReminderTime() async {
    final l10n = context.l10n;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _prefs.memoirReminderHour,
        minute: _prefs.memoirReminderMinute,
      ),
    );
    if (picked == null || !mounted) return;

    await _prefs.setMemoirReminder(
      enabled: true,
      hour: picked.hour,
      minute: picked.minute,
    );
    await _memoirNotifications.syncSchedule();
    if (!mounted) return;

    ProteinBar.success(
      context,
      l10n.memoirReminderEnabledToast(picked.format(context)),
      icon: LucideIcons.clock,
    );
  }

  Future<void> _handleMemoirLockToggle(bool requestedValue) async {
    final l10n = context.l10n;
    await _prefs.setMemoirLock(enabled: requestedValue);
    if (!mounted) return;

    if (requestedValue) {
      final formattedTime = TimeOfDay(
        hour: _prefs.memoirLockHour,
        minute: _prefs.memoirLockMinute,
      ).format(context);
      ProteinBar.success(
        context,
        l10n.memoirTimeLockEnabledToast(formattedTime),
        icon: LucideIcons.lock,
      );
    } else {
      ProteinBar.success(
        context,
        l10n.memoirTimeLockDisabledToast,
        icon: LucideIcons.lockOpen,
      );
    }
  }

  Future<void> _handlePickMemoirLockTime() async {
    final l10n = context.l10n;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _prefs.memoirLockHour,
        minute: _prefs.memoirLockMinute,
      ),
    );
    if (picked == null || !mounted) return;

    await _prefs.setMemoirLock(
      enabled: true,
      hour: picked.hour,
      minute: picked.minute,
    );
    if (!mounted) return;

    ProteinBar.success(
      context,
      l10n.memoirTimeLockEnabledToast(picked.format(context)),
      icon: LucideIcons.clock,
    );
  }

  Future<bool> _confirmWifiBeforeDownload() async {
    final onWifi = await _ollama.isConnectedToWifi();
    if (onWifi) return true;
    if (!mounted) return false;

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final cardSurface =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor =
        isDark ? AppColors.borderDark : AppColors.borderLight;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.wifiOff,
                  color: AppColors.error,
                  size: 24,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.wifiWarningTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.wifiWarningBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: secondaryColor,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text(l10n.cancelButton),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('wifi_warning_confirm_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: AppColors.textPrimaryDark,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(
                        l10n.wifiWarningConfirm,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _handleInstallModel(String modelId) async {
    final l10n = context.l10n;
    if (_prefs.isModelInstalled(modelId)) {
      _prefs.triggerAppRefresh();
      if (!mounted) return;
      ProteinBar.success(
        context,
        l10n.aiModelAlreadyInstalledToast,
        icon: LucideIcons.circleCheck,
      );
      return;
    }

    final proceed = await _confirmWifiBeforeDownload();
    if (!proceed || !mounted) return;

    final installed = await _ollama.installModel(modelId);
    if (!mounted) return;

    if (installed) {
      ProteinBar.success(
        context,
        l10n.aiModelInstalledToast,
        icon: LucideIcons.download,
      );
    } else if (_ollama.wasLastInstallCancelled) {
      ProteinBar(
        context,
        l10n.aiModelDownloadCancelledToast,
        icon: LucideIcons.x,
      );
    } else {
      final reason = _ollama.lastInstallError;
      ProteinBar.fail(
        context,
        (reason != null && reason.isNotEmpty)
            ? l10n.aiModelInstallFailedWithReasonToast(reason)
            : l10n.aiModelInstallFailedToast,
      );
    }
  }

  Future<void> _handleDeleteModel(String modelId) async {
    final l10n = context.l10n;
    final deleted = await _ollama.deleteModel(modelId);
    if (!mounted) return;

    if (deleted) {
      ProteinBar.success(
        context,
        l10n.aiModelDeletedToast,
        icon: LucideIcons.trash2,
      );
    }
  }

  Future<void> _handleModelDropdownChanged(String modelId) async {
    final oldModelId = _prefs.selectedModelId;
    if (oldModelId == modelId) return;

    final l10n = context.l10n;
    final wasOldInstalled = _prefs.isModelInstalled(oldModelId);
    final isNewAlreadyInstalled = _prefs.isModelInstalled(modelId);

    await _prefs.setSelectedModelId(modelId);
    _prefs.triggerAppRefresh();
    if (!mounted) return;

    if (isNewAlreadyInstalled) {
      ProteinBar.success(
        context,
        l10n.aiModelAlreadyInstalledToast,
        icon: LucideIcons.cpu,
      );
    } else {
      ProteinBar.success(
        context,
        l10n.aiModelSwitchedToast(ModelSelectorCard.titleForId(l10n, modelId)),
        icon: LucideIcons.cpu,
      );
    }

    if (wasOldInstalled && mounted) {
      final oldTitle = ModelSelectorCard.titleForId(l10n, oldModelId);
      final deleteOld = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.swapModelDeleteOldTitle),
          content: Text(l10n.swapModelDeleteOldBody(oldTitle)),
          actions: [
            TextButton(
              key: const ValueKey('keep_old_model_button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.keepOldModelButton),
            ),
            FilledButton(
              key: const ValueKey('delete_old_model_button'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.textPrimaryDark,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.deleteOldModelButton),
            ),
          ],
        ),
      );

      if (deleteOld == true && mounted) {
        await _handleDeleteModel(oldModelId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sectionColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;

    return Scaffold(
      appBar: const CustomAppBar.settings(),
      body: SafeArea(
        top: false,
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ValueListenableBuilder<String>(
            valueListenable: _prefs.languageCodeNotifier,
            builder: (context, languageCode, _) {
              return SettingsLanguageTile(
                selectedCode: languageCode,
                onLanguageChanged: _handleLanguageChanged,
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.isDarkModeNotifier,
            builder: (context, isDarkMode, _) {
              return SettingsToggleTile.theme(
                isDark: isDarkMode,
                onChanged: (value) => _prefs.setDarkMode(value),
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.requireFingerprintLockNotifier,
            builder: (context, isLockEnabled, _) {
              return SettingsToggleTile.biometrics(
                isEnabled: isLockEnabled,
                onChanged: _handleFingerprintToggle,
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.memoirReminderEnabledNotifier,
            builder: (context, isReminderEnabled, _) {
              return ValueListenableBuilder<int>(
                valueListenable: _prefs.memoirReminderHourNotifier,
                builder: (context, hour, _) {
                  return ValueListenableBuilder<int>(
                    valueListenable: _prefs.memoirReminderMinuteNotifier,
                    builder: (context, minute, _) {
                      return MemoirReminderTile(
                        isEnabled: isReminderEnabled,
                        hour: hour,
                        minute: minute,
                        onToggleChanged: _handleMemoirReminderToggle,
                        onPickTime: _handlePickMemoirReminderTime,
                      );
                    },
                  );
                },
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.memoirLockEnabledNotifier,
            builder: (context, isLockEnabled, _) {
              return ValueListenableBuilder<int>(
                valueListenable: _prefs.memoirLockHourNotifier,
                builder: (context, hour, _) {
                  return ValueListenableBuilder<int>(
                    valueListenable: _prefs.memoirLockMinuteNotifier,
                    builder: (context, minute, _) {
                      return MemoirReminderTile.timeLock(
                        isEnabled: isLockEnabled,
                        hour: hour,
                        minute: minute,
                        onToggleChanged: _handleMemoirLockToggle,
                        onPickTime: _handlePickMemoirLockTime,
                      );
                    },
                  );
                },
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _prefs.isAiEnabledNotifier,
            builder: (context, isAiEnabled, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SettingsToggleTile.aiOptIn(
                    isEnabled: isAiEnabled,
                    onChanged: (value) => _prefs.setAiEnabled(value),
                  ),
                  if (isAiEnabled) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        l10n.aiModelSectionTitle,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: sectionColor,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    ValueListenableBuilder<String>(
                      valueListenable: _prefs.selectedModelIdNotifier,
                      builder: (context, selectedId, _) {
                        return ValueListenableBuilder<Set<String>>(
                          valueListenable: _prefs.installedModelIdsNotifier,
                          builder: (context, installedIds, _) {
                            return ValueListenableBuilder<String?>(
                              valueListenable:
                                  _ollama.installingModelIdNotifier,
                              builder: (context, installingId, _) {
                                return ValueListenableBuilder<double?>(
                                  valueListenable:
                                      _ollama.installProgressNotifier,
                                  builder: (context, progress, _) {
                                    return ValueListenableBuilder<int>(
                                      valueListenable:
                                          _ollama.downloadedBytesNotifier,
                                      builder: (context, downloadedBytes, _) {
                                        return ValueListenableBuilder<int>(
                                          valueListenable:
                                              _ollama.totalBytesNotifier,
                                          builder: (context, totalBytes, _) {
                                            final isInstalled =
                                                installedIds.contains(
                                                  selectedId,
                                                );
                                            final isInstalling =
                                                installingId == selectedId;
                                            return ModelSelectorCard(
                                              selectedModelId: selectedId,
                                              onModelChanged:
                                                  _handleModelDropdownChanged,
                                              isInstalled: isInstalled,
                                              isInstalling: isInstalling,
                                              installProgress: progress,
                                              downloadedBytes: downloadedBytes,
                                              totalBytes: totalBytes,
                                              onInstall: () =>
                                                  _handleInstallModel(
                                                    selectedId,
                                                  ),
                                              onDelete: () =>
                                                  _handleDeleteModel(
                                                    selectedId,
                                                  ),
                                              onCancelDownload:
                                                  _ollama.cancelDownload,
                                            );
                                          },
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
      ),
    );
  }
}
