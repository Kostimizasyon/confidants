/// A reflection note tied to a person mentioned in a Memoir entry.
///
/// Persisted directly inside the entry's `.md` file under `## Interactions`
/// and parsed back out on load.
class MemoirInteraction {
  final int? profileId;
  final String personName;
  final String note;

  const MemoirInteraction({
    this.profileId,
    required this.personName,
    this.note = '',
  });

  MemoirInteraction copyWith({
    int? profileId,
    bool clearProfileId = false,
    String? personName,
    String? note,
  }) {
    return MemoirInteraction(
      profileId: clearProfileId ? null : (profileId ?? this.profileId),
      personName: personName ?? this.personName,
      note: note ?? this.note,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MemoirInteraction &&
        other.profileId == profileId &&
        other.personName == personName &&
        other.note == note;
  }

  @override
  int get hashCode => Object.hash(profileId, personName, note);
}

/// Core entity for a single daily Memoir entry.
///
/// Full Markdown text and [interactions] live in the `.md` file at [filePath];
/// SQLite indexes [dateKey], [filePath], [isFinalized], [score], and timestamps
/// for fast month score sheet rendering.
class MemoirEntry {
  /// Memoir calendar floor: `01.12.2026` (D/M/Y).
  static final DateTime minDate = DateTime(2026, 12, 1);

  final String dateKey;
  final String filePath;
  final bool isFinalized;
  final int? score;
  final String bodyMarkdown;
  final List<MemoirInteraction> interactions;
  final int createdAt;
  final int updatedAt;

  const MemoirEntry({
    required this.dateKey,
    required this.filePath,
    this.isFinalized = false,
    this.score,
    this.bodyMarkdown = '',
    this.interactions = const <MemoirInteraction>[],
    required this.createdAt,
    required this.updatedAt,
  });

  factory MemoirEntry.draft({
    required String dateKey,
    required String filePath,
    String bodyMarkdown = '',
    List<MemoirInteraction> interactions = const <MemoirInteraction>[],
    int? createdAt,
    int? updatedAt,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return MemoirEntry(
      dateKey: dateKey,
      filePath: filePath,
      isFinalized: false,
      score: null,
      bodyMarkdown: bodyMarkdown,
      interactions: interactions,
      createdAt: createdAt ?? now,
      updatedAt: updatedAt ?? now,
    );
  }

  factory MemoirEntry.fromDbMap(
    Map<String, dynamic> map, {
    String bodyMarkdown = '',
    List<MemoirInteraction> interactions = const <MemoirInteraction>[],
  }) {
    return MemoirEntry(
      dateKey: map['date_key'] as String,
      filePath: map['file_path'] as String,
      isFinalized: (map['is_finalized'] as int? ?? 0) == 1,
      score: map['score'] as int?,
      bodyMarkdown: bodyMarkdown,
      interactions: interactions,
      createdAt: map['created_at'] as int? ?? 0,
      updatedAt: map['updated_at'] as int? ?? 0,
    );
  }

  DateTime? get date => parseDateKey(dateKey);

  Map<String, dynamic> toDbMap() {
    return <String, dynamic>{
      'date_key': dateKey,
      'file_path': filePath,
      'is_finalized': isFinalized ? 1 : 0,
      'score': score,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  MemoirEntry copyWith({
    String? dateKey,
    String? filePath,
    bool? isFinalized,
    int? score,
    bool clearScore = false,
    String? bodyMarkdown,
    List<MemoirInteraction>? interactions,
    int? createdAt,
    int? updatedAt,
  }) {
    return MemoirEntry(
      dateKey: dateKey ?? this.dateKey,
      filePath: filePath ?? this.filePath,
      isFinalized: isFinalized ?? this.isFinalized,
      score: clearScore ? null : (score ?? this.score),
      bodyMarkdown: bodyMarkdown ?? this.bodyMarkdown,
      interactions: interactions ?? this.interactions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Strips time components so all calendar comparisons use local midnight.
  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Formats [date] as a sortable ISO date key (`YYYY-MM-DD`).
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses an ISO date key (`YYYY-MM-DD`) into local midnight.
  static DateTime? parseDateKey(String key) {
    final parts = key.trim().split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, m, d);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }

  /// Returns whether [date] falls within the allowed Memoir range
  /// (`01.12.2026` through [today], inclusive).
  static bool isDateSelectable(DateTime date, {DateTime? today}) {
    final normalized = normalizeDate(date);
    final ceiling = normalizeDate(today ?? DateTime.now());
    return !normalized.isBefore(minDate) && !normalized.isAfter(ceiling);
  }
}
