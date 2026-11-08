import 'dart:convert';
import 'dart:io';
import 'package:llamadart/llamadart.dart';
import '../data_models/user_profile.dart';
import 'database_helper.dart';
import 'export_service.dart';

/// Provides tool definitions and execution handlers allowing Ollama / local LLM
/// models to query both the SQLite database ([DatabaseHelper]) and exported
/// JSON context chunk files ([ExportService]).
class AiToolsService {
  AiToolsService._();

  static final AiToolsService instance = AiToolsService._();

  DatabaseHelper _dbHelper = DatabaseHelper.instance;
  ExportService _exportService = ExportService.instance;

  /// Allows injecting custom instances for testing.
  void configureForTesting({
    DatabaseHelper? dbHelper,
    ExportService? exportService,
  }) {
    if (dbHelper != null) _dbHelper = dbHelper;
    if (exportService != null) _exportService = exportService;
  }

  /// Ollama `/api/chat` compatible tool definitions.
  static const List<Map<String, dynamic>> ollamaToolsSchema = [
    {
      'type': 'function',
      'function': {
        'name': 'query_sqlite_confidants',
        'description':
            'Search Confidants stored in the local SQLite database by keyword (name, nickname, notes, likes, dislikes, hobbies, important dates/events) or filter by favorites.',
        'parameters': {
          'type': 'object',
          'properties': {
            'query': {
              'type': 'string',
              'description':
                  'Keyword to search across confidant names, nicknames, notes, likes, dislikes, hobbies, important dates, or important events.',
            },
            'favorites_only': {
              'type': 'boolean',
              'description': 'If true, only return favorite confidants.',
            },
          },
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': 'get_sqlite_confidant_by_name',
        'description':
            'Fetch the full structured SQLite profile and custom attributes for a specific Confidant by name or nickname.',
        'parameters': {
          'type': 'object',
          'properties': {
            'name': {
              'type': 'string',
              'description': 'Full or partial name or nickname of the confidant.',
            },
          },
          'required': ['name'],
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': 'query_json_context_chunks',
        'description':
            'Search exported JSON context chunk files on disk by keyword or profile_hash.',
        'parameters': {
          'type': 'object',
          'properties': {
            'keyword': {
              'type': 'string',
              'description':
                  'Case-insensitive keyword to match against exported JSON chunk payloads.',
            },
            'profile_hash': {
              'type': 'string',
              'description': 'Optional SHA-256 profile_hash to match directly.',
            },
          },
        },
      },
    },
    {
      'type': 'function',
      'function': {
        'name': 'list_all_confidants_summary',
        'description':
            'List a summary of all training-enabled Confidants from both SQLite and JSON context chunks.',
        'parameters': {
          'type': 'object',
          'properties': {},
        },
      },
    },
  ];

  /// Builds on-device `llamadart` [ToolDefinition]s for all 5 GGUF models so
  /// they can query both SQLite and exported JSON context chunks directly.
  List<ToolDefinition> buildLlamaDartTools() {
    return [
      ToolDefinition(
        name: 'query_sqlite_confidants',
        description:
            'Search Confidants stored in the local SQLite database by keyword (name, nickname, notes, likes, dislikes, hobbies, important dates/events) or filter by favorites.',
        parameters: [
          ToolParam.string(
            'query',
            description:
                'Keyword to search across confidant names, nicknames, notes, likes, dislikes, hobbies, important dates, or important events.',
          ),
          ToolParam.boolean(
            'favorites_only',
            description: 'If true, only return favorite confidants.',
          ),
        ],
        handler: (params) =>
            executeToolCall('query_sqlite_confidants', params.raw),
      ),
      ToolDefinition(
        name: 'get_sqlite_confidant_by_name',
        description:
            'Fetch the full structured SQLite profile and custom attributes for a specific Confidant by name or nickname.',
        parameters: [
          ToolParam.string(
            'name',
            description: 'Full or partial name or nickname of the confidant.',
            required: true,
          ),
        ],
        handler: (params) =>
            executeToolCall('get_sqlite_confidant_by_name', params.raw),
      ),
      ToolDefinition(
        name: 'query_json_context_chunks',
        description:
            'Search exported JSON context chunk files on disk by keyword or profile_hash.',
        parameters: [
          ToolParam.string(
            'keyword',
            description:
                'Case-insensitive keyword to match against exported JSON chunk payloads.',
          ),
          ToolParam.string(
            'profile_hash',
            description: 'Optional SHA-256 profile_hash to match directly.',
          ),
        ],
        handler: (params) =>
            executeToolCall('query_json_context_chunks', params.raw),
      ),
      ToolDefinition(
        name: 'list_all_confidants_summary',
        description:
            'List a summary of all training-enabled Confidants from both SQLite and JSON context chunks.',
        parameters: const [],
        handler: (params) =>
            executeToolCall('list_all_confidants_summary', params.raw),
      ),
    ];
  }

  /// Executes a named tool call and returns a JSON-encoded result string.
  Future<String> executeToolCall(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    switch (toolName) {
      case 'query_sqlite_confidants':
        final query = (arguments['query'] as String?)?.trim() ?? '';
        final favoritesOnly = arguments['favorites_only'] == true;
        final results = await querySqliteConfidants(
          query: query,
          favoritesOnly: favoritesOnly,
        );
        return jsonEncode({
          'source': 'sqlite',
          'count': results.length,
          'confidants': results,
        });

      case 'get_sqlite_confidant_by_name':
        final name = (arguments['name'] as String?)?.trim() ?? '';
        final results = await getSqliteConfidantByName(name);
        return jsonEncode({
          'source': 'sqlite',
          'count': results.length,
          'confidants': results,
        });

      case 'query_json_context_chunks':
        final keyword = (arguments['keyword'] as String?)?.trim() ?? '';
        final profileHash =
            (arguments['profile_hash'] as String?)?.trim() ?? '';
        final chunks = await queryJsonContextChunks(
          keyword: keyword,
          profileHash: profileHash,
        );
        return jsonEncode({
          'source': 'json_chunks',
          'count': chunks.length,
          'chunks': chunks,
        });

      case 'list_all_confidants_summary':
        final summary = await listAllConfidantsSummary();
        return jsonEncode(summary);

      default:
        return jsonEncode({
          'error': 'Unknown tool: $toolName',
        });
    }
  }

  /// Queries training-enabled profiles in SQLite across all personal fields.
  Future<List<Map<String, dynamic>>> querySqliteConfidants({
    String query = '',
    bool favoritesOnly = false,
  }) async {
    final profiles = await _dbHelper.getTrainingEnabledProfiles();
    final tokens = query
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9ğüşıöç]+'))
        .where((t) => t.length >= 2)
        .toList();

    final matched = <Map<String, dynamic>>[];
    for (final profile in profiles) {
      if (favoritesOnly && !profile.isFavorite) continue;
      final exported = _profileToToolJson(profile);
      if (tokens.isEmpty) {
        matched.add(exported);
      } else {
        final serialized = jsonEncode(exported).toLowerCase();
        if (tokens.any(serialized.contains)) {
          matched.add(exported);
        }
      }
    }
    return matched;
  }

  /// Finds specific Confidants in SQLite matching [name] in name or nickname.
  Future<List<Map<String, dynamic>>> getSqliteConfidantByName(
    String name,
  ) async {
    final trimmed = name.trim().toLowerCase();
    if (trimmed.isEmpty) return const [];
    final profiles = await _dbHelper.getTrainingEnabledProfiles();
    return profiles
        .where((p) {
          final n = p.name.toLowerCase();
          final nick = (p.nickname ?? '').toLowerCase();
          return n.contains(trimmed) || nick.contains(trimmed);
        })
        .map(_profileToToolJson)
        .toList();
  }

  /// Queries exported `.json` context chunk files via [ExportService].
  Future<List<Map<String, dynamic>>> queryJsonContextChunks({
    String keyword = '',
    String profileHash = '',
  }) async {
    List<File> files;
    try {
      files = await _exportService.listChunkFiles();
    } on Object {
      files = const [];
    }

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

    final hashTrimmed = profileHash.trim().toLowerCase();
    final tokens = keyword
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9ğüşıöç]+'))
        .where((t) => t.length >= 2)
        .toList();

    return payloads.where((chunk) {
      if (hashTrimmed.isNotEmpty) {
        final h = ((chunk['profile_hash'] as String?) ?? '').toLowerCase();
        if (h != hashTrimmed) return false;
      }
      if (tokens.isEmpty) return true;
      final raw = jsonEncode(chunk).toLowerCase();
      return tokens.any(raw.contains);
    }).toList();
  }

  /// Returns a combined overview from both SQLite and exported JSON chunks.
  Future<Map<String, dynamic>> listAllConfidantsSummary() async {
    final sqliteProfiles = await _dbHelper.getTrainingEnabledProfiles();
    final jsonChunks = await queryJsonContextChunks();
    return {
      'sqlite_count': sqliteProfiles.length,
      'json_chunk_count': jsonChunks.length,
      'confidants': sqliteProfiles.map(_profileToToolJson).toList(),
    };
  }

  Map<String, dynamic> _profileToToolJson(UserProfile p) {
    return {
      'id': p.id,
      ...p.toExportJson(),
    };
  }
}
