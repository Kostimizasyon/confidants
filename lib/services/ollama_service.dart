import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data_models/ai_model_config.dart';
import 'ai_tools_service.dart';
import 'memoir_notification_service.dart';
import 'preferences_service.dart';

/// Manages on-device GGUF model downloads from HuggingFace (`AiModelConfig.downloadUrl`),
/// on-device LLM inference via `llamadart` (`LlamaEngine`) across all 5 configured
/// models (`SmolLM2 360M`, `Qwen 2.5 0.5B`, `Llama 3.2 1B`, `Qwen 2.5 1.5B`,
/// `Llama 3.2 3B`), plus optional local Ollama daemon (`/api/pull`, `/api/delete`,
/// `/api/tags`, `/api/chat`) interoperability and Wi-Fi checks.
class OllamaService {
  OllamaService._();

  static final OllamaService instance = OllamaService._();

  static const MethodChannel _downloadChannel =
      MethodChannel('com.tozaring.confidants/download_service');

  final PreferencesService _prefs = PreferencesService.instance;

  /// Currently installing model ID, or `null` if idle.
  final ValueNotifier<String?> installingModelIdNotifier =
      ValueNotifier<String?>(null);

  /// Installation progress between `0.0` and `1.0`, or `null` if idle.
  final ValueNotifier<double?> installProgressNotifier =
      ValueNotifier<double?>(null);

  /// Bytes downloaded so far for the active model installation.
  final ValueNotifier<int> downloadedBytesNotifier = ValueNotifier<int>(0);

  /// Total bytes expected for the active model installation (`0` if unknown).
  final ValueNotifier<int> totalBytesNotifier = ValueNotifier<int>(0);

  bool? _wifiOverrideForTest;
  bool _simulateInstallForTest = false;
  bool _simulateHoldInstallForTest = false;
  Completer<void>? _simulatedHoldCompleter;
  String? _simulatedInstallFailureForTest;
  Directory? _modelsDirOverrideForTest;
  String? _downloadUrlOverrideForTest;
  String? _lastInstallError;
  bool _wasCancelled = false;
  bool _cancelRequested = false;
  bool _nativeBridgeInitialized = false;
  HttpClient? _activeDownloadClient;

  LlamaEngine? _engine;
  String? _loadedModelId;

  /// Human-readable reason why the most recent [installModel] call failed, or
  /// `null` if the last install succeeded.
  String? get lastInstallError => _lastInstallError;

  /// Whether the most recent [installModel] call was cancelled by the user.
  bool get wasLastInstallCancelled => _wasCancelled;

  /// Formats a byte count into a human-readable string (e.g. `154.2 MB`).
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    final mb = bytes / (1024 * 1024);
    if (mb >= 1024) {
      final gb = mb / 1024;
      return '${gb.toStringAsFixed(2)} GB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Allows overriding Wi-Fi detection in widget/unit tests.
  void setWifiOverrideForTesting(bool? isWifi) {
    _wifiOverrideForTest = isWifi;
  }

  /// Enables or disables fast simulated installs for widget tests.
  /// In production (`false`), `installModel` downloads the real `.gguf` file
  /// from `AiModelConfig.downloadUrl`.
  void setSimulateInstallForTesting(bool simulate) {
    _simulateInstallForTest = simulate;
  }

  /// Holds a simulated install in progress until [cancelDownload] is called,
  /// allowing widget tests to verify live `x / X` MB progress and cancellation.
  void setSimulateHoldInstallForTesting(bool hold) {
    _simulateHoldInstallForTest = hold;
  }

  /// Simulates an installation failure with a specific [reason] in widget tests.
  void setSimulatedInstallFailureForTesting(String? reason) {
    _simulatedInstallFailureForTest = reason;
  }

  /// Overrides the local directory where `.gguf` models are stored during tests.
  void setModelsDirectoryForTesting(Directory? dir) {
    _modelsDirOverrideForTest = dir;
  }

  /// Overrides the model download URL during tests.
  void setDownloadUrlOverrideForTesting(String? url) {
    _downloadUrlOverrideForTest = url;
  }

  /// Cancels the currently running model download, if any.
  Future<void> cancelDownload() async {
    _cancelRequested = true;
    _wasCancelled = true;
    try {
      _activeDownloadClient?.close(force: true);
      _activeDownloadClient = null;
    } on Object {
      // Ignore client abort exception
    }
    if (_simulatedHoldCompleter != null &&
        !_simulatedHoldCompleter!.isCompleted) {
      _simulatedHoldCompleter!.complete();
    }
    await _stopNativeDownloadNotification();
  }

  /// Returns the local directory where downloaded `.gguf` model files live.
  Future<Directory> getModelsDirectory() async {
    if (_modelsDirOverrideForTest != null) {
      if (!await _modelsDirOverrideForTest!.exists()) {
        await _modelsDirOverrideForTest!.create(recursive: true);
      }
      return _modelsDirOverrideForTest!;
    }
    final docsDir = await getApplicationDocumentsDirectory();
    final modelsDir = Directory(p.join(docsDir.path, 'ai_models'));
    if (!await modelsDir.exists()) {
      await modelsDir.create(recursive: true);
    }
    return modelsDir;
  }

  /// Returns the local `.gguf` [File] for [modelId].
  Future<File> getModelFile(String modelId) async {
    final config = AiModelConfig.resolve(selectedId: modelId);
    final dir = await getModelsDirectory();
    return File(p.join(dir.path, config.defaultFileName));
  }

  /// Returns `true` if the `.gguf` file for [modelId] exists on disk and is non-empty.
  Future<bool> isGgufFileDownloaded(String modelId) async {
    try {
      final file = await getModelFile(modelId);
      if (!await file.exists()) return false;
      final length = await file.length();
      return length > 1024;
    } on Object {
      return false;
    }
  }

  /// Checks whether the device appears to be on a Wi-Fi / LAN interface.
  /// Returns `false` if only cellular/mobile interfaces are found or if
  /// uncertain so the user can be warned about not using Wi-Fi.
  Future<bool> isConnectedToWifi() async {
    if (_wifiOverrideForTest != null) return _wifiOverrideForTest!;
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final nativeWifi =
            await _downloadChannel.invokeMethod<bool>('isConnectedToWifi');
        if (nativeWifi != null) return nativeWifi;
      } on Object {
        // Fall through to NetworkInterface inspection
      }
    }
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.any,
      );
      if (interfaces.isEmpty) return false;
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.contains('wlan') ||
            name.contains('swlan') ||
            name.contains('wi-fi') ||
            name.contains('wifi') ||
            name.contains('en0') ||
            name.contains('eth')) {
          return true;
        }
      }
      return false;
    } on Object {
      return false;
    }
  }

  Future<void> _requestNativeDownloadPermissions() async {
    if (_simulateInstallForTest ||
        _simulatedInstallFailureForTest != null ||
        kIsWeb ||
        !Platform.isAndroid) {
      return;
    }
    try {
      await _downloadChannel.invokeMethod<bool>('requestDownloadPermissions');
    } on Object {
      // Ignore if channel is unavailable
    }
  }

  /// Initializes the Android notification bridge so tapping the notification's
  /// Cancel button aborts an active download and tapping a completed download
  /// routes straight to the Chat tab.
  Future<void> initNotificationBridge() async {
    if (kIsWeb || !Platform.isAndroid) return;
    _ensureNativeChannelHandler();
    try {
      final pendingTab = await _downloadChannel.invokeMethod<String>(
        'consumePendingOpenTab',
      );
      if (pendingTab != null && pendingTab.isNotEmpty) {
        MemoirNotificationService.instance.handleNotificationPayload(
          pendingTab,
        );
      }
    } on Object {
      // Ignore if native channel is unavailable (e.g. unit tests)
    }
  }

  void _ensureNativeChannelHandler() {
    if (_nativeBridgeInitialized) return;
    _nativeBridgeInitialized = true;
    _downloadChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onNotificationCancelRequested':
          await cancelDownload();
          break;
        case 'onOpenTabRequested':
          final tab = call.arguments as String?;
          MemoirNotificationService.instance.handleNotificationPayload(tab);
          break;
      }
    });
  }

  AppLocalizations _resolveActiveL10n() {
    final code = _prefs.languageCode;
    if (code == 'en') return lookupAppLocalizations(const Locale('en'));
    if (code == 'tr') return lookupAppLocalizations(const Locale('tr'));
    try {
      final platformLocale =
          WidgetsBinding.instance.platformDispatcher.locale;
      if (platformLocale.languageCode == 'tr') {
        return lookupAppLocalizations(const Locale('tr'));
      }
    } catch (_) {}
    return lookupAppLocalizations(const Locale('en'));
  }

  Future<void> _updateNativeDownloadNotification({
    required String title,
    required String body,
    required int progress,
    required AppLocalizations l10n,
  }) async {
    if (_simulateInstallForTest ||
        _simulatedInstallFailureForTest != null ||
        kIsWeb ||
        !Platform.isAndroid) {
      return;
    }
    _ensureNativeChannelHandler();
    try {
      await _downloadChannel.invokeMethod<bool>('startOrUpdateDownload', {
        'title': title,
        'body': body,
        'progress': progress,
        'channelName': l10n.modelDownloadNotifChannelName,
        'channelDescription': l10n.modelDownloadNotifChannelDesc,
        'cancelLabel': l10n.modelDownloadNotifCancelAction,
      });
    } on Object {
      // Ignore notification error
    }
  }

  Future<void> _stopNativeDownloadNotification({
    String? completedTitle,
    String? completedBody,
    AppLocalizations? l10n,
  }) async {
    if (_simulateInstallForTest ||
        _simulatedInstallFailureForTest != null ||
        kIsWeb ||
        !Platform.isAndroid) {
      return;
    }
    try {
      await _downloadChannel.invokeMethod<bool>('stopDownload', {
        'completedTitle': completedTitle,
        'completedBody': completedBody,
        'channelName': l10n?.modelDownloadNotifChannelName,
        'channelDescription': l10n?.modelDownloadNotifChannelDesc,
      });
    } on Object {
      // Ignore notification stop error
    }
  }

  /// Synchronizes installed models by checking downloaded `.gguf` files on disk
  /// for all 5 models (`AiModelConfig.allModelIds`) and any reachable Ollama
  /// server (`/api/tags`), updating [PreferencesService].
  Future<Set<String>> syncInstalledModels() async {
    if (_simulateInstallForTest) {
      return Set<String>.from(_prefs.installedModelIds);
    }

    final verifiedInstalled = <String>{};

    // 1. Check actual downloaded .gguf files on device storage for all 5 models
    for (final id in AiModelConfig.allModelIds) {
      if (await isGgufFileDownloaded(id)) {
        verifiedInstalled.add(id);
      }
    }

    // 2. Also check optional local Ollama daemon (/api/tags)
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 1200);
      final uri = Uri.parse('${_prefs.ollamaBaseUrl}/api/tags');
      final req = await client.getUrl(uri);
      final resp =
          await req.close().timeout(const Duration(milliseconds: 1500));
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic> && decoded['models'] is List) {
          final remoteTags = <String>{};
          for (final item in decoded['models'] as List) {
            if (item is Map<String, dynamic>) {
              final name = (item['name'] as String?)?.toLowerCase() ?? '';
              if (name.isNotEmpty) remoteTags.add(name);
            }
          }
          for (final id in AiModelConfig.allModelIds) {
            final cfg = AiModelConfig.resolve(selectedId: id);
            final tag = cfg.ollamaTag.toLowerCase();
            if (remoteTags.any((t) => t == tag || t.startsWith('$tag:'))) {
              verifiedInstalled.add(id);
            }
          }
        }
      }
      client.close();
    } on Object {
      // Ollama daemon not running; rely on verified on-device .gguf files.
    }

    await _prefs.setInstalledModels(verifiedInstalled);
    return verifiedInstalled;
  }

  /// Downloads and installs [modelId] directly from its HuggingFace `.gguf`
  /// `downloadUrl` onto device storage (or via Ollama `/api/pull` if a local
  /// daemon is used) and updates [PreferencesService].
  Future<bool> installModel(String modelId) async {
    _lastInstallError = null;
    _wasCancelled = false;
    _cancelRequested = false;
    downloadedBytesNotifier.value = 0;
    totalBytesNotifier.value = 0;

    if (_simulatedInstallFailureForTest != null) {
      installingModelIdNotifier.value = modelId;
      installProgressNotifier.value = 0.15;
      try {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        _lastInstallError = _simulatedInstallFailureForTest;
        return false;
      } finally {
        installingModelIdNotifier.value = null;
        installProgressNotifier.value = null;
        downloadedBytesNotifier.value = 0;
        totalBytesNotifier.value = 0;
      }
    }

    if (_simulateInstallForTest) {
      if (_prefs.isModelInstalled(modelId)) return true;
      installingModelIdNotifier.value = modelId;
      installProgressNotifier.value = 0.45;
      downloadedBytesNotifier.value = 221 * 1024 * 1024;
      totalBytesNotifier.value = 491 * 1024 * 1024;
      try {
        if (_simulateHoldInstallForTest) {
          _simulatedHoldCompleter = Completer<void>();
          await _simulatedHoldCompleter!.future;
          if (_cancelRequested) {
            _wasCancelled = true;
            return false;
          }
        } else {
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        installProgressNotifier.value = 1.0;
        await _prefs.markModelInstalled(modelId);
        return true;
      } finally {
        _simulatedHoldCompleter = null;
        installingModelIdNotifier.value = null;
        installProgressNotifier.value = null;
        downloadedBytesNotifier.value = 0;
        totalBytesNotifier.value = 0;
      }
    }

    if (await isGgufFileDownloaded(modelId)) {
      await _prefs.markModelInstalled(modelId);
      return true;
    }

    final config = AiModelConfig.resolve(selectedId: modelId);
    final l10n = _resolveActiveL10n();
    final effectiveUrl = _downloadUrlOverrideForTest ?? config.downloadUrl;
    installingModelIdNotifier.value = modelId;
    installProgressNotifier.value = 0.01;

    await _requestNativeDownloadPermissions();
    await _updateNativeDownloadNotification(
      title: l10n.modelDownloadNotifProgressTitle(config.displayName),
      body: l10n.modelDownloadNotifStartingBody,
      progress: 0,
      l10n: l10n,
    );

    try {
      // Primary: Download the actual .gguf file from effectiveUrl
      final targetFile = await getModelFile(modelId);
      final downloaded = await _downloadGgufFromUrl(
        config: config,
        url: effectiveUrl,
        targetFile: targetFile,
        l10n: l10n,
      );

      if (_cancelRequested) {
        _wasCancelled = true;
        await _stopNativeDownloadNotification();
        return false;
      }

      if (downloaded) {
        _lastInstallError = null;
        await _prefs.markModelInstalled(modelId);
        await _stopNativeDownloadNotification(
          completedTitle: l10n.modelDownloadNotifDoneTitle(config.displayName),
          completedBody: l10n.modelDownloadNotifDoneBody,
          l10n: l10n,
        );
        return true;
      }

      // Secondary fallback: if user is running a local Ollama daemon without direct HF access
      final pulledFromOllama = await _tryPullFromOllama(config.ollamaTag);
      if (pulledFromOllama) {
        _lastInstallError = null;
        await _prefs.markModelInstalled(modelId);
        await _stopNativeDownloadNotification(
          completedTitle: l10n.modelDownloadNotifDoneTitle(config.displayName),
          completedBody: l10n.modelDownloadNotifDoneBody,
          l10n: l10n,
        );
        return true;
      }

      await _stopNativeDownloadNotification();
      _lastInstallError ??= 'Could not download ${config.defaultFileName}';
      return false;
    } on Object catch (e) {
      await _stopNativeDownloadNotification();
      if (_cancelRequested) {
        _wasCancelled = true;
        return false;
      }
      _lastInstallError ??= _formatInstallError(e);
      return false;
    } finally {
      installingModelIdNotifier.value = null;
      installProgressNotifier.value = null;
      downloadedBytesNotifier.value = 0;
      totalBytesNotifier.value = 0;
    }
  }

  String _formatInstallError(Object error) {
    if (error is SocketException) {
      return 'Network error (${error.message})';
    }
    if (error is HandshakeException || error is TlsException) {
      return 'TLS/SSL connection failed (${error.toString()})';
    }
    if (error is TimeoutException) {
      return 'Connection timed out while downloading model';
    }
    if (error is FileSystemException) {
      return 'Storage error (${error.message})';
    }
    if (error is HttpException) {
      return 'HTTP error (${error.message})';
    }
    return error.toString();
  }

  /// Streams the `.gguf` binary from [url] (following HuggingFace CDN redirects)
  /// into `[targetFile].part` and atomically renames it to [targetFile].
  Future<bool> _downloadGgufFromUrl({
    required AiModelConfig config,
    required String url,
    required File targetFile,
    required AppLocalizations l10n,
  }) async {
    final partFile = File('${targetFile.path}.part');
    IOSink? sink;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 25);
    _activeDownloadClient = client;

    try {
      if (await partFile.exists()) {
        await partFile.delete();
      }

      var currentUri = Uri.parse(url);
      HttpClientResponse? response;

      for (var redirects = 0; redirects < 8; redirects++) {
        if (_cancelRequested) {
          _wasCancelled = true;
          return false;
        }
        final request = await client.getUrl(currentUri);
        request.followRedirects = false;
        request.headers.set(
          HttpHeaders.userAgentHeader,
          'Confidants-App/1.0 (Flutter; llamadart)',
        );
        final candidate = await request.close();

        if (candidate.statusCode == HttpStatus.movedPermanently ||
            candidate.statusCode == HttpStatus.found ||
            candidate.statusCode == HttpStatus.seeOther ||
            candidate.statusCode == HttpStatus.temporaryRedirect ||
            candidate.statusCode == HttpStatus.permanentRedirect) {
          final location =
              candidate.headers.value(HttpHeaders.locationHeader);
          await candidate.drain<void>();
          if (location == null || location.isEmpty) {
            _lastInstallError =
                'Redirect from ${currentUri.host} missing Location header';
            return false;
          }
          currentUri = currentUri.resolve(location);
          continue;
        }

        response = candidate;
        break;
      }

      if (response == null) {
        _lastInstallError = 'Too many redirects from ${currentUri.host}';
        return false;
      }

      if (response.statusCode != HttpStatus.ok) {
        _lastInstallError =
            'Server ${currentUri.host} returned HTTP ${response.statusCode}';
        await response.drain<void>();
        return false;
      }

      final totalBytes = response.contentLength;
      if (totalBytes > 0) {
        totalBytesNotifier.value = totalBytes;
      }
      var receivedBytes = 0;
      var lastNotifiedPercent = -1;
      var lastNotifiedMillis = 0;
      sink = partFile.openWrite();

      await for (final chunk in response) {
        if (_cancelRequested) {
          _wasCancelled = true;
          break;
        }
        sink.add(chunk);
        receivedBytes += chunk.length;
        downloadedBytesNotifier.value = receivedBytes;

        double fraction;
        if (totalBytes > 0) {
          fraction = (receivedBytes / totalBytes).clamp(0.01, 0.99);
        } else {
          final mb = receivedBytes / (1024 * 1024);
          fraction = (mb / 500.0).clamp(0.05, 0.95);
        }
        installProgressNotifier.value = fraction;

        final percent = (fraction * 100).round();
        final nowMillis = DateTime.now().millisecondsSinceEpoch;
        if (percent != lastNotifiedPercent &&
            (nowMillis - lastNotifiedMillis >= 400 || percent == 100)) {
          lastNotifiedPercent = percent;
          lastNotifiedMillis = nowMillis;
          final dlStr = formatBytes(receivedBytes);
          final totalStr =
              totalBytes > 0 ? formatBytes(totalBytes) : '...';
          unawaited(
            _updateNativeDownloadNotification(
              title: l10n.modelDownloadNotifProgressTitle(config.displayName),
              body: l10n.modelDownloadNotifProgressBody(
                percent,
                dlStr,
                totalStr,
              ),
              progress: percent,
              l10n: l10n,
            ),
          );
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (_cancelRequested) {
        _wasCancelled = true;
        if (await partFile.exists()) await partFile.delete();
        return false;
      }

      if (receivedBytes < 1024) {
        _lastInstallError =
            'Downloaded file was too small ($receivedBytes bytes)';
        if (await partFile.exists()) await partFile.delete();
        return false;
      }

      if (totalBytes > 0 && receivedBytes < totalBytes) {
        _lastInstallError =
            'Download interrupted (${formatBytes(receivedBytes)} of ${formatBytes(totalBytes)})';
        if (await partFile.exists()) await partFile.delete();
        return false;
      }

      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await partFile.rename(targetFile.path);
      installProgressNotifier.value = 1.0;
      return true;
    } on Object catch (e) {
      if (_cancelRequested) {
        _wasCancelled = true;
      } else {
        _lastInstallError = _formatInstallError(e);
      }
      try {
        await sink?.close();
      } on Object {
        // Ignore close error on cleanup
      }
      try {
        if (await partFile.exists()) {
          await partFile.delete();
        }
      } on Object {
        // Ignore delete error on cleanup
      }
      return false;
    } finally {
      _activeDownloadClient = null;
      client.close();
    }
  }

  Future<bool> _tryPullFromOllama(String ollamaTag) async {
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 1500);
      final uri = Uri.parse('${_prefs.ollamaBaseUrl}/api/pull');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'model': ollamaTag, 'stream': true}));
      final resp = await req.close().timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200) {
        client.close();
        return false;
      }

      await for (final chunk
          in resp.transform(utf8.decoder).transform(const LineSplitter())) {
        if (chunk.trim().isEmpty) continue;
        try {
          final json = jsonDecode(chunk);
          if (json is Map<String, dynamic>) {
            final completed = (json['completed'] as num?)?.toDouble();
            final total = (json['total'] as num?)?.toDouble();
            if (completed != null && total != null && total > 0) {
              installProgressNotifier.value =
                  (completed / total).clamp(0.05, 1.0);
            }
          }
        } on Object {
          continue;
        }
      }
      client.close();
      return true;
    } on Object {
      return false;
    }
  }

  /// Deletes [modelId] from device storage (`.gguf` file), unloads its
  /// [LlamaEngine] if currently active, sends `DELETE /api/delete` to Ollama if
  /// reachable, and removes it from [PreferencesService].
  Future<bool> deleteModel(String modelId) async {
    if (_loadedModelId == modelId) {
      await _disposeEngine();
    }

    if (!_simulateInstallForTest) {
      try {
        final file = await getModelFile(modelId);
        if (await file.exists()) {
          await file.delete();
        }
        final partFile = File('${file.path}.part');
        if (await partFile.exists()) {
          await partFile.delete();
        }
      } on Object {
        // Continue removing from preferences even if file cleanup had an OS lock.
      }
    }

    final config = AiModelConfig.resolve(selectedId: modelId);
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 1200);
      final uri = Uri.parse('${_prefs.ollamaBaseUrl}/api/delete');
      final req = await client.openUrl('DELETE', uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'model': config.ollamaTag}));
      await req.close().timeout(const Duration(milliseconds: 1500));
      client.close();
    } on Object {
      // Proceed with local uninstallation even if daemon is unreachable.
    }

    await _prefs.markModelDeleted(modelId);
    return true;
  }

  Future<void> _disposeEngine() async {
    final prev = _engine;
    _engine = null;
    _loadedModelId = null;
    if (prev != null) {
      try {
        await prev.dispose();
      } on Object {
        // Ignore disposal error.
      }
    }
  }

  /// Ensures the on-device `LlamaEngine` is loaded with the `.gguf` file for
  /// [model]. Supports all 5 models (`SmolLM2 360M`, `Qwen 2.5 0.5B`,
  /// `Llama 3.2 1B`, `Qwen 2.5 1.5B`, `Llama 3.2 3B`).
  Future<LlamaEngine?> _ensureOnDeviceEngineLoaded(AiModelConfig model) async {
    if (_engine != null && _loadedModelId == model.id && _engine!.isReady) {
      return _engine;
    }

    await _disposeEngine();

    final modelFile = await getModelFile(model.id);
    if (!await modelFile.exists()) return null;

    final engine = await LlamaEngine.load(
      LlamaModel(ModelSource.path(modelFile.path)),
      params: const ModelParams(contextSize: 4096),
    );
    _engine = engine;
    _loadedModelId = model.id;
    return engine;
  }

  /// Runs inference with tool-calling support:
  /// 1. First attempts on-device GGUF inference via `llamadart` ([LlamaEngine])
  ///    using the downloaded `.gguf` file for [model] (works for all 5 models).
  /// 2. Next attempts local Ollama HTTP `/api/chat` if an Ollama daemon is running.
  /// 3. Returns `null` if neither is available so [AiService] can fall back.
  Future<String?> chatWithTools({
    required AiModelConfig model,
    required List<Map<String, dynamic>> messages,
    required List<Map<String, dynamic>> tools,
    required Future<String> Function(String name, Map<String, dynamic> args)
        onToolCall,
  }) async {
    // 1. On-device GGUF inference via llamadart if the model's .gguf file is installed
    if (!_simulateInstallForTest && await isGgufFileDownloaded(model.id)) {
      final localReply = await _runOnDeviceLlamaDart(
        model: model,
        messages: messages,
        onToolCall: onToolCall,
      );
      if (localReply != null && localReply.isNotEmpty) {
        return localReply;
      }
    }

    // 2. External Ollama HTTP daemon (/api/chat) if reachable
    return _runOllamaDaemonChat(
      model: model,
      messages: messages,
      tools: tools,
      onToolCall: onToolCall,
    );
  }

  Future<String?> _runOnDeviceLlamaDart({
    required AiModelConfig model,
    required List<Map<String, dynamic>> messages,
    required Future<String> Function(String name, Map<String, dynamic> args)
        onToolCall,
  }) async {
    try {
      final engine = await _ensureOnDeviceEngineLoaded(model);
      if (engine == null) return null;

      String systemPrompt = '';
      String userQuery = '';
      for (final m in messages) {
        final role = m['role'] as String? ?? '';
        final content = m['content'] as String? ?? '';
        if (role == 'system') {
          systemPrompt = content;
        } else if (role == 'user') {
          userQuery = content;
        }
      }
      if (userQuery.isEmpty) return null;

      // Pre-execute SQLite & JSON tools for the query so even compact models
      // (like SmolLM2 360M or Qwen 0.5B) have exact tool results in context.
      final preQueriedSqlite =
          await onToolCall('query_sqlite_confidants', {'query': userQuery});
      final preQueriedJson =
          await onToolCall('query_json_context_chunks', {'keyword': userQuery});

      final enrichedSystemPrompt =
          '$systemPrompt\n\n'
          'Tool Results (SQLite): $preQueriedSqlite\n'
          'Tool Results (JSON Chunks): $preQueriedJson\n'
          'Answer the user concisely and accurately based on the Confidant records above.';

      final session = ChatSession(
        engine,
        maxContextTokens: 4096,
        systemPrompt: enrichedSystemPrompt,
      );

      final capabilities = await engine.capabilities;
      const genParams = GenerationParams(
        maxTokens: 384,
        temp: 0.3,
      );

      // Try native tool-calling loop first when supported by the model & runtime
      if (capabilities.supportsToolCalling) {
        try {
          final llamaTools = AiToolsService.instance.buildLlamaDartTools();
          final loopResult = await session.sendWithTools(
            userQuery,
            tools: llamaTools,
            maxRounds: 3,
            params: genParams,
          );
          final text = loopResult.completion.text.trim();
          if (text.isNotEmpty) {
            return text;
          }
        } on Object {
          session.reset(keepSystemPrompt: true);
        }
      }

      // Direct generation with tool context (ensures all 5 models including
      // SmolLM2 360M and Qwen 0.5B always produce a natural language reply)
      final completion = await session.send(
        userQuery,
        params: genParams,
      );
      final reply = completion.text.trim();
      return reply.isNotEmpty ? reply : null;
    } on Object {
      return null;
    }
  }

  Future<String?> _runOllamaDaemonChat({
    required AiModelConfig model,
    required List<Map<String, dynamic>> messages,
    required List<Map<String, dynamic>> tools,
    required Future<String> Function(String name, Map<String, dynamic> args)
        onToolCall,
  }) async {
    try {
      final workingMessages = List<Map<String, dynamic>>.from(messages);

      for (var round = 0; round < 3; round++) {
        final responseMap = await _postOllamaChat(
          ollamaTag: model.ollamaTag,
          messages: workingMessages,
          tools: tools,
        );
        if (responseMap == null) return null;

        final message = responseMap['message'];
        if (message is! Map<String, dynamic>) return null;

        final toolCalls = message['tool_calls'];
        if (toolCalls is List && toolCalls.isNotEmpty) {
          workingMessages.add(message);
          for (final rawCall in toolCalls) {
            if (rawCall is! Map<String, dynamic>) continue;
            final fn = rawCall['function'];
            if (fn is! Map<String, dynamic>) continue;
            final fnName = (fn['name'] as String?) ?? '';
            final rawArgs = fn['arguments'];
            final args = rawArgs is Map<String, dynamic>
                ? rawArgs
                : (rawArgs is String && rawArgs.isNotEmpty
                    ? (jsonDecode(rawArgs) as Map<String, dynamic>)
                    : <String, dynamic>{});

            final toolResult = await onToolCall(fnName, args);
            workingMessages.add({
              'role': 'tool',
              'content': toolResult,
            });
          }
          continue;
        }

        final content = (message['content'] as String?)?.trim();
        if (content != null && content.isNotEmpty) {
          return content;
        }
        return null;
      }
      return null;
    } on Object {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _postOllamaChat({
    required String ollamaTag,
    required List<Map<String, dynamic>> messages,
    required List<Map<String, dynamic>> tools,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1500);
    try {
      final uri = Uri.parse('${_prefs.ollamaBaseUrl}/api/chat');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'model': ollamaTag,
          'messages': messages,
          'tools': tools,
          'stream': false,
        }),
      );
      final resp = await req.close().timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final body = await resp.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } finally {
      client.close();
    }
  }
}
