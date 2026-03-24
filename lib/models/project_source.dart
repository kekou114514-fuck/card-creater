/// Represents a source material (novel, manga, anime) imported into the project.
enum SourceType { novel, manga, anime }

class ProjectSource {
  final String id;
  final String projectId;
  final String filePath; // Local file path or directory path
  final SourceType type;
  final DateTime addedAt;
  final bool processed;
  final Map<String, dynamic> metadata; // Extra info like duration, page count

  ProjectSource({
    required this.id,
    required this.projectId,
    required this.filePath,
    required this.type,
    required this.addedAt,
    this.processed = false,
    this.metadata = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'file_path': filePath,
      'type': type.index, // Store as int in SQLite
      'added_at': addedAt.toIso8601String(),
      'processed': processed ? 1 : 0,
      'metadata': metadata.toString(), // Simplify for SQLite, better use JSON string
    };
  }

  factory ProjectSource.fromMap(Map<String, dynamic> map) {
    return ProjectSource(
      id: map['id'],
      projectId: map['project_id'],
      filePath: map['file_path'],
      type: SourceType.values[map['type']],
      addedAt: DateTime.parse(map['added_at']),
      processed: map['processed'] == 1,
      // Metadata decoding would need better handling in real app (e.g. jsonDecode)
      metadata: {}, 
    );
  }
}