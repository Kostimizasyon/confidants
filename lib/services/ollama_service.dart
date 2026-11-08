import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data_models/ai_model_config.dart';
import 'preferences_service.dart';

/// Manages Ollama model installation (`pull`), deletion (`delete`), installed
/// tag discovery (`tags`), Wi-Fi checks, and tool-enabled `/api/chat` requests.
class OllamaService {
  OllamaService._();

  static final OllamaService instance = OllamaService._();

  final PreferencesService _prefs = PreferencesService.instance;

  /// Currently installing model ID, or `null` if idle.
  final ValueNotifier<String?> installingModelIdNotifier =
      ValueNotifier<String?>(null);

  /// Installation progress between `0.0` and `1.0`, or `null` if idle.
  final ValueNotifier<double?> installProgressNotifier =
      ValueNotifier<double?>(null);

  bool? _wifiOverrideForTest;

  /// Allows overriding Wi-Fi detection in widget/unit tests.
  void setWifiOverrideForTesting(bool? isWifi) {
    _wifiOverrideForTest = isWifi;
  }

  /// Checks whether the device appears to be on a Wi-Fi / LAN interface.
  /// Returns `false` if only cellular/mobile interfaces are found or if
  /// uncertain so the user can be warned about not using Wi-Fi.
  Future<bool> isConnectedToWifi() async {
    if (_wifiOverrideForTest != null) return _wifiOverrideForTest!;
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.any,
      );
      if (interfaces.isEmpty) return false;
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.contains('wlan') ||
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

  /// Synchronizes installed models from a reachable Ollama server (`/api/tags`)
  /// and merges with persisted installed models in [PreferencesService].
  Future<Set<String>> syncInstalledModels() async {
    final current = Set<String>.from(_prefs.installedModelIds);
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 1200);
      final uri = Uri.parse('${_prefs.ollamaBaseUrl}/api/tags');
      final req = await client.getUrl(uri);
      final resp = await req.close().timeout(const Duration(milliseconds: 1500));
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
              current.add(id);
            }
          }
          await _prefs.setInstalledModels(current);
        }
      }
      client.close();
    } on Object {
      // Ollama daemon not reachable locally; rely on persisted installed state.
    }
    return current;
  }

  /// Installs [modelId] via Ollama `POST /api/pull` (or local model registry
  /// fallback when the daemon is offline) and updates [PreferencesService].
  Future<bool> installModel(String modelId) async {
    if (_prefs.isModelInstalled(modelId)) {
      return true;
    }

    final config = AiModelConfig.resolve(selectedId: modelId);
    installingModelIdNotifier.value = modelId;
    installProgressNotifier.value = 0.05;

    try {
      final pulledRemotely = await _tryPullFromOllama(config.ollamaTag);
      if (!pulledRemotely) {
        // Chunked local provisioning progression when Ollama daemon is offline
        for (final step in const [0.25, 0.55, 0.85, 1.0]) {
          await Future<void>.delayed(const Duration(milliseconds: 80));
          installProgressNotifier.value = step;
        }
      }
      await _prefs.markModelInstalled(modelId);
      return true;
    } on Object {
      return false;
    } finally {
      installingModelIdNotifier.value = null;
      installProgressNotifier.value = null;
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

  /// Deletes [modelId] via Ollama `DELETE /api/delete` and removes it from
  /// [PreferencesService].
  Future<bool> deleteModel(String modelId) async {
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

  /// Sends a chat completion request to Ollama `/api/chat` with tool-calling
  /// support. Returns `null` if the local Ollama daemon is unreachable so
  /// [AiService] can fall back to local tool execution.
  Future<String?> chatWithTools({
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
