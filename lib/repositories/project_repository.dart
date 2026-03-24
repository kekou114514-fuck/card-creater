import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../models/project_source.dart' as model;
import '../providers/app_providers.dart';

// Provider for the ProjectRepository
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ProjectRepository(db);
});

class ProjectRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  ProjectRepository(this._db);

  /// Creates a new project, which is represented by a CharacterCard entry,
  /// and adds the initial media source file.
  Future<String> createNewProject({
    required String characterName,
    required String filePath,
    required int fileType, // Matches ProjectSources.type
    Map<String, dynamic> sourceMetadata = const {},
  }) async {
    final cardId = _uuid.v4();
    final sourceId = _uuid.v4();

    await _db.transaction(() async {
      // 1. Create a placeholder CharacterCard to represent the project
      await _db.into(_db.characterCards).insert(
            CharacterCardsCompanion.insert(
              id: cardId,
              name: characterName,
              description: '正在从 $filePath 分析...',
              jsonData: '{}', // Placeholder JSON
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );

      // 2. Add the source file associated with this project
      await _db.into(_db.projectSources).insert(
            ProjectSourcesCompanion.insert(
              id: sourceId,
              projectId: cardId, // Link source to the card/project
              filePath: filePath,
              type: fileType,
              addedAt: DateTime.now(),
              metadata: Value(jsonEncode(sourceMetadata)),
            ),
          );
    });

    return cardId;
  }

  /// Retrieves the primary source file for a given project.
  Future<model.ProjectSource?> getProjectSource(String projectId) async {
    final query = _db.select(_db.projectSources)
      ..where((tbl) => tbl.projectId.equals(projectId))
      ..limit(1);
      
    final source = await query.getSingleOrNull();

    if (source == null) return null;
    
    // Manual mapping from Drift's `ProjectSource` data class to our model class.
    return model.ProjectSource(
      id: source.id,
      projectId: source.projectId,
      filePath: source.filePath,
      type: model.SourceType.values[source.type],
      addedAt: source.addedAt,
      processed: source.processed,
      metadata: _decodeMetadata(source.metadata),
    );
  }

  /// Adds a new analysis chunk to the database.
  Future<void> addAnalysisChunk({
    required String sourceId,
    required int index,
    required String content,
    String? summary,
  }) async {
    final chunkId = _uuid.v4();
    await _db.into(_db.analysisChunks).insert(
      AnalysisChunksCompanion.insert(
        id: chunkId,
        sourceId: sourceId,
        index: index,
        content: content,
        summary: Value(summary),
      ),
    );
  }

  /// Updates an existing character card with the final generated JSON data.
  Future<void> updateCharacterCard({
    required String projectId,
    required Map<String, dynamic> jsonData,
  }) async {
    final updateCompanion = CharacterCardsCompanion(
      jsonData: Value(jsonEncode(jsonData)),
      // Also update description from the new card data if available
      description: Value(jsonData['description'] ?? '分析完成。'),
      updatedAt: Value(DateTime.now()),
    );

    final query = _db.update(_db.characterCards)
      ..where((tbl) => tbl.id.equals(projectId));
    
    await query.write(updateCompanion);
  }

  Future<void> markSourceProcessed(String sourceId) async {
    final query = _db.update(_db.projectSources)
      ..where((tbl) => tbl.id.equals(sourceId));
    await query.write(
      const ProjectSourcesCompanion(processed: Value(true)),
    );
  }

  Future<void> updateProjectDescription({
    required String projectId,
    required String description,
  }) async {
    final query = _db.update(_db.characterCards)
      ..where((tbl) => tbl.id.equals(projectId));
    await query.write(
      CharacterCardsCompanion(
        description: Value(description),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Map<String, dynamic> _decodeMetadata(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {};
    } catch (_) {
      return {};
    }
  }
}