import 'dart:convert';

/// Represents a Tavern Character Card V2 compatible structure.
class CharacterCardV2 {
  final String name;
  final String description;
  final String firstMes;
  final String mesExample;
  final CharacterBook? characterBook;
  final Map<String, dynamic>? metadata;
  final String? creatorNotes;
  final List<String>? tags;

  CharacterCardV2({
    required this.name,
    required this.description,
    required this.firstMes,
    required this.mesExample,
    this.characterBook,
    this.metadata,
    this.creatorNotes,
    this.tags,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'first_mes': firstMes,
      'mes_example': mesExample,
      'character_book': characterBook?.toJson(),
      'metadata': metadata,
      'creator_notes': creatorNotes,
      'tags': tags,
      'spec': 'chara_card_v2',
      'spec_version': '2.0',
    };
  }

  factory CharacterCardV2.fromJson(Map<String, dynamic> map) {
    return CharacterCardV2(
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      firstMes: map['first_mes'] ?? '',
      mesExample: map['mes_example'] ?? '',
      characterBook: map['character_book'] != null
          ? CharacterBook.fromJson(map['character_book'])
          : null,
      metadata: map['metadata'],
      creatorNotes: map['creator_notes'],
      tags: map['tags'] != null ? List<String>.from(map['tags']) : null,
    );
  }

  String toRawJson() => json.encode(toJson());

  factory CharacterCardV2.fromRawJson(String str) =>
      CharacterCardV2.fromJson(json.decode(str));
}

/// Represents the Character Book (World Info) structure embedded in V2 cards.
class CharacterBook {
  final String? name;
  final String? description;
  final List<CharacterBookEntry> entries;

  CharacterBook({
    this.name,
    this.description,
    this.entries = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'entries': entries.map((e) => e.toJson()).toList(),
    };
  }

  factory CharacterBook.fromJson(Map<String, dynamic> map) {
    return CharacterBook(
      name: map['name'],
      description: map['description'],
      entries: map['entries'] != null
          ? (map['entries'] as List)
              .map((e) => CharacterBookEntry.fromJson(e))
              .toList()
          : [],
    );
  }
}

class CharacterBookEntry {
  final List<String> keys;
  final String content;
  final bool enabled;
  final int? insertionOrder;

  CharacterBookEntry({
    required this.keys,
    required this.content,
    this.enabled = true,
    this.insertionOrder,
  });

  Map<String, dynamic> toJson() {
    return {
      'keys': keys,
      'content': content,
      'enabled': enabled,
      'insertion_order': insertionOrder,
    };
  }

  factory CharacterBookEntry.fromJson(Map<String, dynamic> map) {
    return CharacterBookEntry(
      keys: List<String>.from(map['keys'] ?? []),
      content: map['content'] ?? '',
      enabled: map['enabled'] ?? true,
      insertionOrder: map['insertion_order'],
    );
  }
}