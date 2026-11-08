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
  final ValueNotifier<int> appRefreshRevision = ValueNotifier<int>(0);

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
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
