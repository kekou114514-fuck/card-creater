import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// Tables definition

class ProjectSources extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text()();
  TextColumn get filePath => text()();
  IntColumn get type => integer()(); // 0: Novel, 1: Manga, 2: Anime
  DateTimeColumn get addedAt => dateTime()();
  BoolColumn get processed => boolean().withDefault(const Constant(false))();
  TextColumn get metadata => text().withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {id};
}

class AnalysisChunks extends Table {
  TextColumn get id => text()();
  TextColumn get sourceId => text().references(ProjectSources, #id)();
  IntColumn get index => integer()();
  TextColumn get content => text()(); // Text content or image path
  TextColumn get summary => text().nullable()();
  TextColumn get extractedData => text().withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {id};
}

class CharacterCards extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text()();
  TextColumn get jsonData => text()(); // Stores full V2 JSON
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [ProjectSources, AnalysisChunks, CharacterCards])
class AppDatabase extends _$AppDatabase {
  // After generating code, this class is used to access the database.
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'soulforge_db',
      native: const DriftNativeOptions(
        shareAcrossIsolates: true,
      ),
    );
  }
}