import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data_models/ai_model_config.dart';

class PreferencesService {
  PreferencesService._();

  static final PreferencesService instance = PreferencesService._();

  static const String _keyIsDarkMode = 'is_dark_mode';
  static const String _keyRequireFingerprintLock = 'require_fingerprint_lock';
  static const String _keyIsAiEnabled = 'is_ai_enabled';
  static const String _keySelectedAiModel = 'selected_ai_model';
  static const String _keyInstalledAiModels = 'installed_ai_models';
  static const String _keyOllamaBaseUrl = 'ollama_base_url';
  static const String _keyLocale = 'app_locale';
  static const String _keyLastFinalizedMemoirDate =
      'memoir_last_finalized_date';
  static const String _keyMemoirReminderEnabled = 'memoir_reminder_enabled';
  static const String _keyMemoirReminderHour = 'memoir_reminder_hour';
  static const String _keyMemoirReminderMinute = 'memoir_reminder_minute';
  static const String _keyMemoirLockEnabled = 'memoir_lock_enabled';
  static const String _keyMemoirLockHour = 'memoir_lock_hour';
  static const String _keyMemoirLockMinute = 'memoir_lock_minute';
  static const String defaultOllamaBaseUrl = 'http://127.0.0.1:11434';

  SharedPreferences? _prefs;

  final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<bool> requireFingerprintLockNotifier =
      ValueNotifier<bool>(false);
  final ValueNotifier<bool> isAiEnabledNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String> selectedModelIdNotifier =
      ValueNotifier<String>(AiModelConfig.idQwen25HalfB);
  final ValueNotifier<Set<String>> installedModelIdsNotifier =
      ValueNotifier<Set<String>>(<String>{});
  final ValueNotifier<String> ollamaBaseUrlNotifier =
      ValueNotifier<String>(defaultOllamaBaseUrl);
  final ValueNotifier<String> languageCodeNotifier =
      ValueNotifier<String>('system');
  final ValueNotifier<Locale?> localeNotifier = ValueNotifier<Locale?>(null);
  final ValueNotifier<String?> lastFinalizedMemoirDateNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<bool> memoirReminderEnabledNotifier =
      ValueNotifier<bool>(false);
  final ValueNotifier<int> memoirReminderHourNotifier = ValueNotifier<int>(21);
  final ValueNotifier<int> memoirReminderMinuteNotifier = ValueNotifier<int>(0);
  final ValueNotifier<bool> memoirLockEnabledNotifier =
      ValueNotifier<bool>(true);
  final ValueNotifier<int> memoirLockHourNotifier = ValueNotifier<int>(21);
  final ValueNotifier<int> memoirLockMinuteNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> appRefreshRevision = ValueNotifier<int>(0);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    isDarkModeNotifier.value = _prefs!.getBool(_keyIsDarkMode) ?? true;
    requireFingerprintLockNotifier.value =
        _prefs!.getBool(_keyRequireFingerprintLock) ?? false;
    isAiEnabledNotifier.value = _prefs!.getBool(_keyIsAiEnabled) ?? false;
    selectedModelIdNotifier.value =
        _prefs!.getString(_keySelectedAiModel) ?? AiModelConfig.idQwen25HalfB;
    final storedInstalled =
        _prefs!.getStringList(_keyInstalledAiModels) ?? const <String>[];
    installedModelIdsNotifier.value = Set<String>.from(storedInstalled);
    ollamaBaseUrlNotifier.value =
        _prefs!.getString(_keyOllamaBaseUrl) ?? defaultOllamaBaseUrl;

    final savedLocale = _prefs!.getString(_keyLocale) ?? 'system';
    languageCodeNotifier.value = savedLocale;
    localeNotifier.value = _resolveLocale(savedLocale);

    lastFinalizedMemoirDateNotifier.value =
        _prefs!.getString(_keyLastFinalizedMemoirDate);
    memoirReminderEnabledNotifier.value =
        _prefs!.getBool(_keyMemoirReminderEnabled) ?? false;
    memoirReminderHourNotifier.value =
        _prefs!.getInt(_keyMemoirReminderHour) ?? 21;
    memoirReminderMinuteNotifier.value =
        _prefs!.getInt(_keyMemoirReminderMinute) ?? 0;
    memoirLockEnabledNotifier.value =
        _prefs!.getBool(_keyMemoirLockEnabled) ?? true;
    memoirLockHourNotifier.value = _prefs!.getInt(_keyMemoirLockHour) ?? 21;
    memoirLockMinuteNotifier.value =
        _prefs!.getInt(_keyMemoirLockMinute) ?? 0;
  }

  bool get isDarkMode => isDarkModeNotifier.value;

  bool get requireFingerprintLock => requireFingerprintLockNotifier.value;

  bool get isAiEnabled => isAiEnabledNotifier.value;

  String get selectedModelId => selectedModelIdNotifier.value;

  String get languageCode => languageCodeNotifier.value;

  Locale? get activeLocale => localeNotifier.value;

  AiModelConfig get activeAiModel => AiModelConfig.resolve(
        selectedId: selectedModelIdNotifier.value,
      );

  Set<String> get installedModelIds => installedModelIdsNotifier.value;

  String get ollamaBaseUrl => ollamaBaseUrlNotifier.value;

  String? get lastFinalizedMemoirDate => lastFinalizedMemoirDateNotifier.value;

  bool get memoirReminderEnabled => memoirReminderEnabledNotifier.value;

  int get memoirReminderHour => memoirReminderHourNotifier.value;

  int get memoirReminderMinute => memoirReminderMinuteNotifier.value;

  bool get memoirLockEnabled => memoirLockEnabledNotifier.value;

  int get memoirLockHour => memoirLockHourNotifier.value;

  int get memoirLockMinute => memoirLockMinuteNotifier.value;

  /// Fast 0 ms check against the in-memory/SharedPreferences finalized date flag.
  bool isMemoirFinalizedForDateFast(String dateKey) =>
      lastFinalizedMemoirDateNotifier.value == dateKey;

  /// Advances the stored finalized date monotonically so retroactively filling
  /// an earlier date never clobbers a newer finalized date (such as today).
  Future<void> recordFinalizedMemoirDate(String dateKey) async {
    final current = lastFinalizedMemoirDateNotifier.value;
    if (current != null && dateKey.compareTo(current) < 0) return;
    await setLastFinalizedMemoirDate(dateKey);
  }

  Future<void> setLastFinalizedMemoirDate(String? dateKey) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    if (dateKey == null || dateKey.trim().isEmpty) {
      await prefs.remove(_keyLastFinalizedMemoirDate);
      lastFinalizedMemoirDateNotifier.value = null;
    } else {
      await prefs.setString(_keyLastFinalizedMemoirDate, dateKey);
      lastFinalizedMemoirDateNotifier.value = dateKey;
    }
  }

  Future<void> setMemoirReminder({
    required bool enabled,
    int? hour,
    int? minute,
  }) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(_keyMemoirReminderEnabled, enabled);
    memoirReminderEnabledNotifier.value = enabled;
    if (hour != null) {
      final clampedHour = hour.clamp(0, 23);
      await prefs.setInt(_keyMemoirReminderHour, clampedHour);
      memoirReminderHourNotifier.value = clampedHour;
    }
    if (minute != null) {
      final clampedMinute = minute.clamp(0, 59);
      await prefs.setInt(_keyMemoirReminderMinute, clampedMinute);
      memoirReminderMinuteNotifier.value = clampedMinute;
    }
  }

  Future<void> setMemoirLock({
    required bool enabled,
    int? hour,
    int? minute,
  }) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(_keyMemoirLockEnabled, enabled);
    memoirLockEnabledNotifier.value = enabled;
    if (hour != null) {
      final clampedHour = hour.clamp(0, 23);
      await prefs.setInt(_keyMemoirLockHour, clampedHour);
      memoirLockHourNotifier.value = clampedHour;
    }
    if (minute != null) {
      final clampedMinute = minute.clamp(0, 59);
      await prefs.setInt(_keyMemoirLockMinute, clampedMinute);
      memoirLockMinuteNotifier.value = clampedMinute;
    }
  }

  bool isModelInstalled(String modelId) =>
      installedModelIdsNotifier.value.contains(modelId);

  void triggerAppRefresh() {
    appRefreshRevision.value++;
  }

  Future<void> markModelInstalled(String modelId) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final updated = <String>{...installedModelIdsNotifier.value, modelId};
    await prefs.setStringList(_keyInstalledAiModels, updated.toList());
    installedModelIdsNotifier.value = updated;
    triggerAppRefresh();
  }

  Future<void> markModelDeleted(String modelId) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final updated = <String>{...installedModelIdsNotifier.value}..remove(modelId);
    await prefs.setStringList(_keyInstalledAiModels, updated.toList());
    installedModelIdsNotifier.value = updated;
    triggerAppRefresh();
  }

  Future<void> setInstalledModels(Set<String> modelIds) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final copy = Set<String>.from(modelIds);
    await prefs.setStringList(_keyInstalledAiModels, copy.toList());
    installedModelIdsNotifier.value = copy;
    triggerAppRefresh();
  }

  Future<void> setOllamaBaseUrl(String url) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final cleaned = url.trim().isEmpty ? defaultOllamaBaseUrl : url.trim();
    await prefs.setString(_keyOllamaBaseUrl, cleaned);
    ollamaBaseUrlNotifier.value = cleaned;
  }

  Future<void> setDarkMode(bool value) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsDarkMode, value);
    isDarkModeNotifier.value = value;
  }

  Future<void> setRequireFingerprintLock(bool value) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(_keyRequireFingerprintLock, value);
    requireFingerprintLockNotifier.value = value;
  }

  Future<void> setAiEnabled(bool value) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsAiEnabled, value);
    isAiEnabledNotifier.value = value;
  }

  Future<void> setSelectedModelId(String modelId) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedAiModel, modelId);
    selectedModelIdNotifier.value = modelId;
  }

  Future<void> setLocaleCode(String code) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(_keyLocale, code);
    languageCodeNotifier.value = code;
    localeNotifier.value = _resolveLocale(code);
  }

  static Locale? _resolveLocale(String code) {
    if (code == 'en') return const Locale('en');
    if (code == 'tr') return const Locale('tr');
    return null;
  }
}
