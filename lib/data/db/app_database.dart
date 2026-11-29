import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Stories the user saved (swipe up, or the bookmark on the article screen).
class SavedStories extends Table {
  TextColumn get id => text()();

  /// The whole story as JSON, so Saved works offline and when the feed has moved on.
  TextColumn get json => text()();
  IntColumn get savedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Every story that has been swiped, so it never comes back.
class SeenStories extends Table {
  TextColumn get id => text()();
  TextColumn get action => text()();
  IntColumn get seenAt => integer()();

  /// Normalised headline, so the same story under a different link is also skipped.
  TextColumn get titleKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What the app has learned: feature ("cat:Tech", "src:BBC News") → weight.
class TasteWeights extends Table {
  TextColumn get feature => text()();
  RealColumn get weight => real()();

  @override
  Set<Column> get primaryKey => {feature};
}

/// Small settings (theme, text size, sources switched off, onboarding done).
class Prefs extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [SavedStories, SeenStories, TasteWeights, Prefs])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Add steps here when the schema changes; never drop a user's saved stories.
  );
}
