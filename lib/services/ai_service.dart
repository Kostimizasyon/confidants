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

  Future<String> generateResponse({
    required String userQuery,
    required String noContextMessage,
    required String noMatchMessage,
    required String Function(String modelName, int chunkCount, String summary)
        formatMockResponse,
  }) async {
    final contextChunks = await _exportService.listChunkFiles();
    final parsedChunks = await _readChunkPayloads(contextChunks);
    final sqliteProfiles = await _toolsService.querySqliteConfidants();

    if (parsedChunks.isEmpty && sqliteProfiles.isEmpty) {
      return noContextMessage;
    }

    final effectiveChunks =
        parsedChunks.isNotEmpty ? parsedChunks : sqliteProfiles;
    final systemPrompt = _buildSystemPrompt(effectiveChunks);
    final model = activeModel;

    // 1. Attempt live Ollama inference with SQLite & JSON tool-calling
    final ollamaReply = await _ollamaService.chatWithTools(
      model: model,
      messages: [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userQuery},
      ],
      tools: AiToolsService.ollamaToolsSchema,
      onToolCall: _toolsService.executeToolCall,
    );
    if (ollamaReply != null && ollamaReply.isNotEmpty) {
      return ollamaReply;
    }

    // 2. Local tool-execution fallback querying both SQLite & JSON chunks
    final matchedSummary = await _executeLocalToolsSearch(
      query: userQuery,
      fallbackChunks: effectiveChunks,
      systemPrompt: systemPrompt,
    );

    return formatMockResponse(
      model.displayName,
      effectiveChunks.length,
      matchedSummary ?? noMatchMessage,
    );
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

  Future<String?> _executeLocalToolsSearch({
    required String query,
    required List<Map<String, dynamic>> fallbackChunks,
    required String systemPrompt,
  }) async {
    if (systemPrompt.isEmpty) return null;

    final sqliteHits = await _toolsService.querySqliteConfidants(query: query);
    final jsonHits =
        await _toolsService.queryJsonContextChunks(keyword: query);

    final combinedByHash = <String, Map<String, dynamic>>{};
    for (final item in [...sqliteHits, ...jsonHits]) {
      final key = (item['profile_hash'] as String?) ??
          (item['name'] as String?) ??
          item.hashCode.toString();
      combinedByHash[key] = item;
    }

    if (combinedByHash.isEmpty) {
      // Fallback token check on fallbackChunks
      final tokens = query
          .toLowerCase()
          .split(RegExp(r'[^a-z0-9ğüşıöç]+'))
          .where((t) => t.length >= 2)
          .toList();
      if (tokens.isEmpty) return null;
      for (final chunk in fallbackChunks) {
        final rawText = jsonEncode(chunk).toLowerCase();
        if (tokens.any(rawText.contains)) {
          final key = (chunk['profile_hash'] as String?) ??
              (chunk['name'] as String?) ??
              chunk.hashCode.toString();
          combinedByHash[key] = chunk;
        }
      }
    }

    if (combinedByHash.isEmpty) return null;
    return combinedByHash.values.map(_formatChunkSummary).join('\n\n');
  }

  String _formatChunkSummary(Map<String, dynamic> chunk) {
    final name = (chunk['name'] as String?) ?? '';
    final nickname = chunk['nickname'] as String?;
    final birthday = chunk['birthday'] as String?;
    final notes = (chunk['notes_to_remember'] as String?) ?? '';
    final likes = (chunk['likes'] as List<dynamic>?)?.join(', ') ?? '';
    final dislikes = (chunk['dislikes'] as List<dynamic>?)?.join(', ') ?? '';
    final hobbies = (chunk['hobbies'] as List<dynamic>?)?.join(', ') ?? '';
    final importantDates =
        (chunk['important_dates'] as List<dynamic>?)?.join(', ') ?? '';
    final importantEvents =
        (chunk['important_events'] as List<dynamic>?)?.join(', ') ?? '';
    final custom = chunk['custom_attributes'] as Map<String, dynamic>?;

    final lines = <String>[
      if (nickname != null && nickname.isNotEmpty)
        '• $name ($nickname)'
      else
        '• $name',
      if (birthday != null && birthday.isNotEmpty) '  Birthday: $birthday',
      if (importantDates.isNotEmpty) '  Important Dates: $importantDates',
      if (importantEvents.isNotEmpty) '  Important Events: $importantEvents',
      if (likes.isNotEmpty) '  Likes: $likes',
      if (dislikes.isNotEmpty) '  Dislikes: $dislikes',
      if (hobbies.isNotEmpty) '  Hobbies: $hobbies',
      if (notes.isNotEmpty) '  Notes: $notes',
      if (custom != null && custom.isNotEmpty)
        '  Attributes: ${custom.entries.map((e) => '${e.key}: ${e.value}').join(', ')}',
    ];

    return lines.join('\n');
  }
}
