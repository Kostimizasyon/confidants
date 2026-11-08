import 'dart:convert';
import '../services/contact_index.dart';
import 'contact_item.dart';
import 'custom_field.dart';

class UserProfile {
  final int? id;
  final String profileHash;
  final String name;
  final String? nickname;
  final String phoneNumber;
  final String? email;
  final String? birthday;
  final String notesToRemember;
  final List<String> likes;
  final List<String> dislikes;
  final List<String> hobbies;
  final List<String> importantDates;
  final List<String> importantEvents;
  final String avatarIcon;
  final bool isFavorite;
  final bool isTrainingEnabled;
  final int createdAt;
  final int updatedAt;
  final List<CustomField> customFields;

  String get normalizedPhone => ContactIndex.normalizePhone(phoneNumber);

  const UserProfile({
    this.id,
    required this.profileHash,
    required this.name,
    this.nickname,
    required this.phoneNumber,
    this.email,
    this.birthday,
    this.notesToRemember = '',
    this.likes = const [],
    this.dislikes = const [],
    this.hobbies = const [],
    this.importantDates = const [],
    this.importantEvents = const [],
    this.avatarIcon = 'user',
    this.isFavorite = false,
    this.isTrainingEnabled = true,
    required this.createdAt,
    required this.updatedAt,
    this.customFields = const [],
  });

  factory UserProfile.fromContact({
    required ContactItem contact,
    required String profileHash,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return UserProfile(
      profileHash: profileHash,
      name: contact.displayName,
      phoneNumber: contact.phoneNumber,
      email: contact.email,
      avatarIcon: 'user',
      isFavorite: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory UserProfile.empty({required String profileHash}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return UserProfile(
      profileHash: profileHash,
      name: '',
      phoneNumber: '',
      avatarIcon: 'user',
      isFavorite: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    List<CustomField> customFields = const [],
  }) {
    return UserProfile(
      id: map['id'] as int?,
      profileHash: (map['profile_hash'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      nickname: map['nickname'] as String?,
      phoneNumber: (map['phone_number'] as String?) ?? '',
      email: map['email'] as String?,
      birthday: map['birthday'] as String?,
      notesToRemember: (map['notes_to_remember'] as String?) ?? '',
      likes: _parseStringList(map['likes'] as String?),
      dislikes: _parseStringList(map['dislikes'] as String?),
      hobbies: _parseStringList(map['hobbies'] as String?),
      importantDates: _parseStringList(map['important_dates'] as String?),
      importantEvents: _parseStringList(map['important_events'] as String?),
      avatarIcon: (map['avatar_icon'] as String?) ?? 'user',
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      isTrainingEnabled: (map['is_training_enabled'] as int? ?? 1) == 1,
      createdAt: (map['created_at'] as int?) ?? 0,
      updatedAt: (map['updated_at'] as int?) ?? 0,
      customFields: customFields,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'profile_hash': profileHash,
      'name': name.trim(),
      'nickname': nickname?.trim(),
      'phone_number': phoneNumber.trim(),
      // Derived search-index columns (see ContactIndex); never read back.
      'phone_normalized': ContactIndex.normalizePhone(phoneNumber),
      'name_t9': ContactIndex.toT9(name),
      'email': email?.trim(),
      'birthday': birthday,
      'notes_to_remember': notesToRemember.trim(),
      'likes': _encodeStringList(likes),
      'dislikes': _encodeStringList(dislikes),
      'hobbies': _encodeStringList(hobbies),
      'important_dates': _encodeStringList(importantDates),
      'important_events': _encodeStringList(importantEvents),
      'avatar_icon': avatarIcon,
      'is_favorite': isFavorite ? 1 : 0,
      'is_training_enabled': isTrainingEnabled ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Serializes profile into structured LLM context payload while omitting raw phone numbers for privacy.
  Map<String, dynamic> toExportJson() {
    return {
      'profile_hash': profileHash,
      'name': name.trim(),
      if (nickname != null && nickname!.trim().isNotEmpty)
        'nickname': nickname!.trim(),
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      if (birthday != null && birthday!.isNotEmpty) 'birthday': birthday,
      'notes_to_remember': notesToRemember.trim(),
      'likes': likes,
      'dislikes': dislikes,
      'hobbies': hobbies,
      'important_dates': importantDates,
      'important_events': importantEvents,
      'avatar_icon': avatarIcon,
      'is_favorite': isFavorite,
      'custom_attributes': {
        for (final field in customFields)
          if (field.fieldKey.trim().isNotEmpty)
            field.fieldKey.trim(): field.fieldValue.trim(),
      },
      'updated_at': updatedAt,
    };
  }

  UserProfile copyWith({
    int? id,
    String? profileHash,
    String? name,
    String? nickname,
    String? phoneNumber,
    String? email,
    String? birthday,
    String? notesToRemember,
    List<String>? likes,
    List<String>? dislikes,
    List<String>? hobbies,
    List<String>? importantDates,
    List<String>? importantEvents,
    String? avatarIcon,
    bool? isFavorite,
    bool? isTrainingEnabled,
    int? createdAt,
    int? updatedAt,
    List<CustomField>? customFields,
  }) {
    return UserProfile(
      id: id ?? this.id,
      profileHash: profileHash ?? this.profileHash,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      birthday: birthday ?? this.birthday,
      notesToRemember: notesToRemember ?? this.notesToRemember,
      likes: likes ?? this.likes,
      dislikes: dislikes ?? this.dislikes,
      hobbies: hobbies ?? this.hobbies,
      importantDates: importantDates ?? this.importantDates,
      importantEvents: importantEvents ?? this.importantEvents,
      avatarIcon: avatarIcon ?? this.avatarIcon,
      isFavorite: isFavorite ?? this.isFavorite,
      isTrainingEnabled: isTrainingEnabled ?? this.isTrainingEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      customFields: customFields ?? this.customFields,
    );
  }

  static List<String> _parseStringList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final trimmed = raw.trim();
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          return decoded
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
      } on Object {
        // Fallback to comma-separated below.
      }
    }
    return raw
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static String _encodeStringList(List<String> items) {
    final cleaned = items
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (cleaned.isEmpty) return '';
    return jsonEncode(cleaned);
  }
}
