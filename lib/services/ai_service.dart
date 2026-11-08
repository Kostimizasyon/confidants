import 'dart:convert';
import 'dart:io';
import '../data_models/ai_model_config.dart';
import 'ai_tools_service.dart';
import 'database_helper.dart';
import 'export_service.dart';
import 'ollama_service.dart';
import 'preferences_service.dart';

class AiService {
  AiService._();

  static final AiService instance = AiService._();

  final ExportService _exportService = ExportService.instance;
  final PreferencesService _prefs = PreferencesService.instance;
  final OllamaService _ollamaService = OllamaService.instance;
  final AiToolsService _toolsService = AiToolsService.instance;

  AiModelConfig get activeModel => _prefs.activeAiModel;

  Future<int> getIndexedChunkCount() async {
    final files = await _exportService.listChunkFiles();
    if (files.isNotEmpty) return files.length;
    try {
      final sqliteProfiles =
          await DatabaseHelper.instance.getTrainingEnabledProfiles();
      return sqliteProfiles.length;
    } on Object {
      return 0;
    }
  }

  /// Generates a response strictly using an installed AI model (`llamadart`
  /// on-device GGUF engine or Ollama daemon) equipped with SQLite & JSON tools.
  /// Non-model mock/keyword chat fallbacks have been removed.
  Future<String> generateResponse({
    required String userQuery,
    required String noContextMessage,
  }) async {
    final model = activeModel;
    if (!_prefs.isModelInstalled(model.id)) {
      throw StateError('No AI model installed for ${model.id}');
    }

    final contextChunks = await _exportService.listChunkFiles();
    final parsedChunks = await _readChunkPayloads(contextChunks);
    final sqliteProfiles = await _toolsService.querySqliteConfidants();

    if (parsedChunks.isEmpty && sqliteProfiles.isEmpty) {
      return noContextMessage;
    }

    final effectiveChunks =
        parsedChunks.isNotEmpty ? parsedChunks : sqliteProfiles;
    final systemPrompt = _buildSystemPrompt(effectiveChunks);

    final modelReply = await _ollamaService.chatWithTools(
      model: model,
      messages: [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userQuery},
      ],
      tools: AiToolsService.ollamaToolsSchema,
      onToolCall: _toolsService.executeToolCall,
    );

    if (modelReply != null && modelReply.isNotEmpty) {
      return modelReply;
    }

    throw StateError('Model inference returned no response.');
  }

  Future<List<Map<String, dynamic>>> _readChunkPayloads(
    List<File> files,
  ) async {
    final payloads = <Map<String, dynamic>>[];
    for (final file in files) {
      try {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          payloads.add(decoded);
        }
      } on Object {
        continue;
      }
    }
    return payloads;
  }

  String _buildSystemPrompt(List<Map<String, dynamic>> chunks) {
    final buffer = StringBuffer(
      'You are Confidants AI, an offline personal memory assistant. '
      'You have tools to query the local SQLite database '
      '(query_sqlite_confidants, get_sqlite_confidant_by_name) and '
      'exported JSON context chunks (query_json_context_chunks, '
      'list_all_confidants_summary). Answer strictly using verified '
      'Confidant records:\n',
    );
    for (final chunk in chunks) {
      buffer.writeln(jsonEncode(chunk));
    }
    return buffer.toString();
  }
}
